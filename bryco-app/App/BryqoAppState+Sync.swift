import BryqoDomain
import Foundation
import SwiftData

/// The device is the source of truth; the cloud is a backup, joined with it once per opening.
extension BryqoAppState {
    /// The account whose progress is on this device. `nil` before the first sync.
    var ownerUID: String? {
        get { defaults.string(forKey: "bryqo.syncedAccountId") }
        set { defaults.set(newValue, forKey: "bryqo.syncedAccountId") }
    }

    /// Reconciles local progress with the account's cloud backup; does nothing while signed out.
    /// Called on launch and every time the app comes back to the foreground, so a launch without
    /// internet catches up as soon as the connection returns.
    func syncWithCloud() async {
        guard !isSyncing, !isDeletingAccount, let uid = signedInUID() else { return }
        isSyncing = true
        defer { isSyncing = false }

        let avatarRevision = avatarRevision
        let remote: CloudBackup?
        let photo: Data?
        switch await cloudStore.load(uid: uid) {
        case .found(let backup, let cloudPhoto): (remote, photo) = (backup, cloudPhoto)
        case .notFound: (remote, photo) = (nil, nil)
        case .unavailable: return
            // Offline or unknown. Writing now could overwrite a real backup with empty local
            // progress (a reinstall opened without internet), so wait for the next sync.
        }
        // The person may have signed out, or into another account, or be deleting this one.
        guard signedInUID() == uid, !isDeletingAccount else { return }
        var revision = avatarRevision
        if let ownerUID, ownerUID != uid {
            // Before the device changes owner: one person's photo never enters another account.
            await eraseAvatar()
            revision = self.avatarRevision
            guard signedInUID() == uid, !isDeletingAccount else { return }
        }
        reconcile(with: remote, uid: uid)
        await reconcileAvatar(with: photo, uid: uid, since: revision)
    }

    private func reconcile(with remote: CloudBackup?, uid: String) {
        let isSameOwner = ownerUID == nil || ownerUID == uid
        var merged = AccountSync.reconcile(
            local: learnerData(), remote: remote, isSameOwner: isSameOwner, today: today, now: now()
        )
        merged.state.progress = upToDate(merged.state.progress)

        profile = merged.state.profile
        progress = merged.state.progress
        replaceReviews(with: merged.reviews)
        replaceMastery(with: merged.mastery)
        replaceChallenges(with: merged.challenges)
        if !isSameOwner { deletePracticeHistory() }
        practiceRevision += 1
        saveOnDevice()

        ownerUID = uid
        reconciledCloudUID = uid
        cloudStore.saveReconciled(merged.backup, uid: uid)
    }

    private func learnerData() -> LearnerData {
        LearnerData(
            state: userState,
            reviews: fetchReviews(FetchDescriptor()).map(\.reviewState),
            mastery: mastery,
            challenges: challengeProgress
        )
    }

    // MARK: - Rows

    /// How firm each concept is, by lesson.
    var mastery: [String: MasteryLevel] {
        _ = practiceRevision
        return Dictionary(
            rows(ConceptMastery.self).compactMap { row in MasteryLevel(rawValue: row.level).map { (row.lessonId, $0) } },
            uniquingKeysWith: max
        )
    }

    private func replaceReviews(with reviews: [ReviewState]) {
        var pending = Dictionary(reviews.map { ($0.lessonId, $0) }) { $1 }
        for row in rows(LessonReview.self) {
            if let review = pending.removeValue(forKey: row.lessonId) { row.apply(review) } else { modelContext.delete(row) }
        }
        pending.values.forEach { modelContext.insert(LessonReview($0)) }
        reviewsChanged()
    }

    private func replaceMastery(with mastery: [String: MasteryLevel]) {
        var pending = mastery
        for row in rows(ConceptMastery.self) {
            if let level = pending.removeValue(forKey: row.lessonId) { row.level = level.rawValue } else { modelContext.delete(row) }
        }
        pending.forEach { modelContext.insert(ConceptMastery(lessonId: $0, level: $1)) }
    }

    private func replaceChallenges(with challenges: [String: ChallengeProgress]) {
        var pending = challenges
        for row in rows(ChallengeRecord.self) {
            if let progress = pending.removeValue(forKey: row.challengeId) { row.apply(progress) } else { modelContext.delete(row) }
        }
        pending.values.forEach { modelContext.insert(ChallengeRecord($0)) }
    }

    /// Answers and trainings stay only on the device: another account starts without them.
    func deletePracticeHistory() {
        rows(PracticeAnswerRecord.self).forEach(modelContext.delete)
        rows(TrainingDay.self).forEach(modelContext.delete)
        challengeDrafts = [:]
    }

    func rows<Row: PersistentModel>(_ type: Row.Type, where predicate: Predicate<Row>? = nil) -> [Row] {
        do {
            return try modelContext.fetch(FetchDescriptor(predicate: predicate))
        } catch {
            reportPersistenceError(error, "fetch_\(type)")
            return []
        }
    }
}

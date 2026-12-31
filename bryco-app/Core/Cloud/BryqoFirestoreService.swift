import BryqoDomain
import FirebaseFirestore
import Foundation

/// The backup in Firestore, in the `users/{uid}` document the Android app also uses.
final class BryqoFirestoreService: UserCloudStore {
    private let db = Firestore.firestore()

    func load(uid: String) async -> CloudLoadResult {
        do {
            // Only the server's answer counts: joining with an old copy would send old data back.
            let snapshot = try await document(uid).getDocument(source: .server)
            guard snapshot.exists, let data = snapshot.data() else { return .notFound }
            return .found(UserDocument.decode(data.mapValues(Self.fromFirestore), in: .current))
        } catch {
            // Offline, timeout, permission: we don't know what is there.
            return .unavailable
        }
    }

    func saveReconciled(_ backup: CloudBackup, uid: String) {
        let state = UserDocument.encode(backup.state, in: .current, now: .now)
        write(state.merging(UserDocument.encodeReviews(backup.reviews)) { $1 }, uid: uid)
        // On their own: if the published rules don't accept one of these fields yet, the rest of
        // the backup still goes through.
        if !backup.mastery.isEmpty { saveMastery(backup.mastery, uid: uid) }
        if !backup.solvedChallengeIds.isEmpty { saveSolvedChallenges(backup.solvedChallengeIds, uid: uid) }
    }

    func save(_ state: UserState, uid: String) {
        write(UserDocument.encode(state, in: .current, now: .now), uid: uid)
    }

    func saveReviews(_ reviews: [ReviewState], uid: String) {
        write(UserDocument.encodeReviews(reviews), uid: uid)
    }

    func saveMastery(_ mastery: [String: MasteryLevel], uid: String) {
        write(UserDocument.encodeMastery(mastery), uid: uid)
    }

    func saveSolvedChallenges(_ ids: Set<String>, uid: String) {
        write(UserDocument.encodeSolvedChallenges(ids), uid: uid)
    }

    func deleteReviews(uid: String) {
        write(["reviews": FieldValue.delete()], uid: uid)
    }

    func saveLessonProgress(lessonId: String, mistakes: Int, uid: String) {
        document(uid).collection("lessonProgress").document(lessonId)
            .setData(["completedAt": Date.now, "mistakes": min(max(mistakes, 0), 1000)], completion: nil)
    }

    private func document(_ uid: String) -> DocumentReference { db.collection("users").document(uid) }

    private func write(_ fields: [String: Any], uid: String) {
        document(uid).setData(fields, merge: true, completion: nil)
    }

    /// Firestore takes a `Date` but gives back a `Timestamp`, also inside maps.
    private static func fromFirestore(_ value: Any) -> Any {
        switch value {
        case let timestamp as Timestamp: timestamp.dateValue()
        case let map as [String: Any]: map.mapValues(fromFirestore)
        default: value
        }
    }
}

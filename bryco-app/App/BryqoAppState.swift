import BryqoDomain
import SwiftUI
import Observation
import SwiftData
import UserNotifications
import WidgetKit

@Observable
final class BryqoAppState {
    /// Shared with SwiftUI (`.modelContainer`) so `@Query` views read the same store.
    @ObservationIgnored let modelContainer: ModelContainer
    @ObservationIgnored private let modelContext: ModelContext
    /// Bumped whenever review rows change, so views reading review counts re-render.
    /// SwiftData fetches are not observed by the Observation framework on their own.
    private var reviewsRevision = 0
    @ObservationIgnored private var persistedState: PersistedUserState
    @ObservationIgnored let notificationManager: BryqoNotificationManager
    /// Where preferences (theme, reminder) are stored.
    @ObservationIgnored private let defaults: UserDefaults
    @ObservationIgnored let authManager = BryqoAuthManager()
    /// The app only opens with an account. UI tests turn this off: they have no Firebase.
    var requiresAccount = true
    /// Lesson catalog: bundled content, replaced by a newer remote catalog when one arrives.
    let content: ContentRepository
    @ObservationIgnored private let cloudStore: any UserCloudStore
    /// Prevents overlapping syncs when launch and "back to foreground" fire close together.
    @ObservationIgnored private var isSyncing = false
    /// The cloud account this session has reconciled with. Writes go to the cloud only after
    /// that: until then local progress may be empty (a reinstall opened offline) and pushing it
    /// would overwrite the real backup. Everything is still saved locally in the meantime.
    @ObservationIgnored private var reconciledCloudUID: String?
    /// The signed-in account; injectable so tests can act as a signed-in user.
    @ObservationIgnored private var signedInUID: () -> String? = { nil }

    /// Where local saves are mirrored, or `nil` while the cloud hasn't been reconciled.
    private var cloudUIDForWrites: String? {
        guard let uid = signedInUID(), uid == reconciledCloudUID else { return nil }
        return uid
    }

    var profile: OnboardingProfile?
    var progress = UserProgress()

    /// The system's appearance unless the learner picked one in Perfil › Aparência.
    var appearance: AppearancePreference = .system {
        didSet { defaults.set(appearance.rawValue, forKey: "bryqo.appearance") }
    }
    var notificationsEnabled: Bool = false
    /// Whether progress is reaching disk; drives the warning banner.
    private(set) var persistenceHealth: PersistenceHealth = .healthy
    /// The current time; injectable so tests can pick any day.
    @ObservationIgnored let now: () -> Date
    @ObservationIgnored private let reportPersistenceError: (Error, String) -> Void
    var pendingStreakMilestone: Int? = nil

    /// Decoded once, off the main thread, so the profile never decodes a photo while rendering.
    private(set) var avatarImage: UIImage?
    @ObservationIgnored private let avatarStore: AvatarStore

    /// - Parameters:
    ///   - inMemory: when `true`, uses a throwaway in-memory store instead of the on-disk one.
    ///     Kept out of production call sites (defaults to `false`) and used by tests so each case
    ///     starts from a clean, isolated state.
    ///   - openStore: opens the on-disk store. Injected so tests can simulate a store that fails
    ///     to open (for example, a migration error).
    ///   - reportPersistenceError: where persistence failures are reported (Crashlytics by default).
    ///   - notificationManager: schedules the daily reminder. In memory, it gets a center that
    ///     schedules nothing, so tests never touch the system's notifications.
    ///   - defaults: where preferences are stored. In memory, a throwaway suite.
    ///   - now: the clock every rule about days and hearts reads.
    init(
        inMemory: Bool = false,
        openStore: (() throws -> ModelContainer)? = nil,
        reportPersistenceError: @escaping (Error, String) -> Void = BryqoAnalytics.recordPersistenceError,
        cloudStore: (any UserCloudStore)? = nil,
        signedInUID: (() -> String?)? = nil,
        content: ContentRepository? = nil,
        avatarStore: AvatarStore? = nil,
        notificationManager: BryqoNotificationManager? = nil,
        defaults: UserDefaults? = nil,
        now: @escaping () -> Date = Date.init
    ) {
        self.now = now
        self.notificationManager = notificationManager
            ?? (inMemory ? BryqoNotificationManager(center: NoNotifications()) : BryqoNotificationManager())
        self.defaults = defaults ?? (inMemory ? UserDefaults(suiteName: "bryqo-tests-\(UUID().uuidString)")! : .standard)
        self.avatarStore = avatarStore ?? (inMemory
            ? AvatarStore(fileURL: FileManager.default.temporaryDirectory
                .appendingPathComponent("bryqo-avatar-\(UUID().uuidString).jpg"))
            : AvatarStore())
        // Tests (inMemory) get a throwaway cache so they never read content saved by the app.
        self.content = content ?? (inMemory
            ? ContentRepository(environment: ContentEnvironment(cache: ContentCache(
                directory: FileManager.default.temporaryDirectory.appendingPathComponent("bryqo-content-\(UUID().uuidString)")
            )))
            : ContentRepository())
        self.reportPersistenceError = reportPersistenceError
        self.cloudStore = cloudStore ?? BryqoFirestoreService()
        let schema = Schema(versionedSchema: BryqoSchemaV6.self)
        let makeInMemoryContainer = {
            try! ModelContainer(
                for: schema,
                configurations: ModelConfiguration(schema: schema, isStoredInMemoryOnly: true)
            )
        }
        let openOnDiskStore = openStore ?? {
            try ModelContainer(
                for: schema,
                migrationPlan: BryqoMigrationPlan.self,
                configurations: ModelConfiguration(schema: schema)
            )
        }

        if inMemory {
            modelContainer = makeInMemoryContainer()
        } else {
            do {
                modelContainer = try openOnDiskStore()
            } catch {
                // Keep the app usable, but never silently: report it and warn the user that
                // nothing will survive closing the app.
                reportPersistenceError(error, "open_store")
                modelContainer = makeInMemoryContainer()
                persistenceHealth = .temporaryStorage
            }
        }

        // The main context is the one `@Query` uses, so app writes show up in views immediately.
        modelContext = modelContainer.mainContext

        var results: [PersistedUserState] = []
        do {
            results = try modelContext.fetch(FetchDescriptor<PersistedUserState>())
        } catch {
            reportPersistenceError(error, "fetch_user_state")
        }
        if let existing = results.first {
            persistedState = existing
        } else {
            let newState = PersistedUserState()
            modelContext.insert(newState)
            persistedState = newState
            saveContext(operation: "create_user_state")
        }

        progress = UserProgress(
            completedLessonIds: Set(persistedState.completedLessonIds),
            xp: persistedState.xp,
            streakDays: persistedState.streakDays,
            earnedMaterials: persistedState.earnedMaterials,
            hearts: persistedState.hearts,
            lastActivityDate: persistedState.lastActivityDate.map { CalendarDay($0, in: .current) },
            earnedAchievementIds: Set(persistedState.earnedAchievementIds),
            perfectLessonCount: persistedState.perfectLessonCount,
            streakFreezeCount: persistedState.streakFreezeCount,
            dailyMinutesStudied: persistedState.dailyMinutesStudied,
            dailyXpEarned: persistedState.dailyXpEarned,
            heartsUpdatedAt: persistedState.heartsUpdatedAt
        )

        if let name = persistedState.displayName,
           let experience = persistedState.experience,
           let goal = persistedState.goal {
            profile = OnboardingProfile(
                displayName: name,
                experience: experience,
                goal: goal,
                dailyGoalMinutes: persistedState.dailyGoalMinutes,
                accountCreatedDate: persistedState.accountCreatedDate
            )
        }

        if let saved = self.defaults.string(forKey: "bryqo.appearance").flatMap(AppearancePreference.init) {
            appearance = saved
        } else if let wasLight = self.defaults.object(forKey: "bryqo.isLightMode") as? Bool {
            // The old on/off switch: whoever flipped it made a choice, so keep it.
            appearance = wasLight ? .light : .dark
        }
        notificationsEnabled = self.defaults.bool(forKey: "bryqo.notifications.enabled")

        appBecameActive()

        // Set last: the default captures self, which needs every stored property initialized.
        let authManager = self.authManager
        self.signedInUID = signedInUID ?? { authManager.currentUID }
    }

    // MARK: - New day

    /// Everything that depends on the day, for when the app comes back to the foreground.
    func appBecameActive() {
        startNewDayIfNeeded()
        applyStreakDecay()
        applyHeartRegeneration()
    }

    var today: CalendarDay { CalendarDay(now(), in: .current) }

    /// Changes the progress with one of the rules, saving only when something is different.
    private func apply(_ rule: (UserProgress) -> UserProgress) {
        let next = rule(progress)
        guard next != progress else { return }
        progress = next
        save()
    }

    /// Zeroes the daily goal once the last activity was before today. `init` only covers a cold
    /// launch: iOS often keeps the app in memory overnight.
    func startNewDayIfNeeded() {
        apply { GamificationRules.startNewDayIfNeeded($0, today: today) }
    }

    /// Consume a streak freeze (or reset) when the user missed more than one day.
    /// Called on init and foreground so decay applies even without completing a lesson.
    func applyStreakDecay() {
        apply { GamificationRules.applyStreakDecay($0, today: today) }
    }

    func applyHeartRegeneration() {
        apply { GamificationRules.applyHeartRegeneration($0, now: now()) }
    }

    /// Date when the next heart will finish regenerating. Nil if hearts are full.
    var nextHeartAt: Date? { GamificationRules.nextHeartAt(progress) }

    // MARK: - Firestore sync

    /// Reconciles local progress with the account's cloud backup; does nothing while signed out. Called on launch
    /// and every time the app comes back to the foreground, so a launch without internet
    /// catches up as soon as the connection returns.
    // MARK: - Avatar

    func loadAvatar() async {
        guard avatarImage == nil, let data = await avatarStore.load() else { return }
        avatarImage = await UIImage(data: data)?.byPreparingForDisplay()
    }

    /// Shrinks and stores a picked photo. The work happens off the main actor; only the
    /// final assignment runs here. Throws `CancellationError` if a newer photo replaced it.
    func setAvatar(_ photo: Data) async throws {
        let avatar = try await avatarStore.save(photo)
        let image = await UIImage(data: avatar)?.byPreparingForDisplay()
        try Task.checkCancellation()
        avatarImage = image
    }

    func syncWithCloud() async {
        guard !isSyncing else { return }
        isSyncing = true
        defer { isSyncing = false }
        guard let uid = signedInUID() else { return }
        await sync(uid: uid)
    }

    /// Local progress is the source of truth; the cloud is a backup. Separate from
    /// `syncWithCloud` so tests can run it without Firebase Auth.
    func sync(uid: String) async {
        switch await cloudStore.loadUserData(uid: uid) {
        case .found(let remote):
            reconciledCloudUID = uid
            mergeRemote(remote)   // saves, which now also pushes the merged result
            await cloudStore.saveUserData(uid: uid, snapshot: buildSnapshot())
        case .notFound:
            // Confirmed by the server: first backup for this account.
            reconciledCloudUID = uid
            await cloudStore.saveUserData(uid: uid, snapshot: buildSnapshot())
        case .unavailable:
            // Offline or unknown. Writing now could overwrite a real backup with empty local
            // progress (e.g. a reinstall opened without internet), so wait for the next sync.
            break
        }
    }

    // Non-private so tests can exercise the local↔remote merge in isolation.
    func mergeRemote(_ remote: FirestoreUserSnapshot) {
        progress.xp = max(progress.xp, remote.xp)
        progress.streakDays = max(progress.streakDays, remote.streakDays)
        // The cloud copy is input like any other: keep it inside what the app can show.
        progress.hearts = min(max(remote.hearts, 0), UserProgress.maxHearts)
        progress.heartsUpdatedAt = remote.heartsUpdatedAt
        progress.completedLessonIds.formUnion(remote.completedLessonIds)

        let localSet = Set(progress.earnedMaterials)
        for m in remote.earnedMaterials where !localSet.contains(m) {
            progress.earnedMaterials.append(m)
        }
        progress.earnedAchievementIds.formUnion(remote.earnedAchievementIds)
        progress.perfectLessonCount = max(progress.perfectLessonCount, remote.perfectLessonCount)
        progress.streakFreezeCount = max(progress.streakFreezeCount, remote.streakFreezeCount)

        let remoteDay = remote.lastActivityDate.map { CalendarDay($0, in: .current) }
        progress.lastActivityDate = [progress.lastActivityDate, remoteDay].compactMap(\.self).max()
        if remoteDay == today {
            progress.dailyXpEarned = max(progress.dailyXpEarned, remote.dailyXpEarned)
        }

        if profile == nil,
           let name = remote.displayName,
           let exp = remote.experience,
           let g = remote.goal {
            profile = OnboardingProfile(
                displayName: name,
                experience: exp,
                goal: g,
                dailyGoalMinutes: remote.dailyGoalMinutes,
                accountCreatedDate: remote.accountCreatedDate
            )
        }

        save()
        applyHeartRegeneration()
    }

    private func buildSnapshot() -> FirestoreUserSnapshot {
        var s = FirestoreUserSnapshot()
        s.xp = progress.xp
        s.streakDays = progress.streakDays
        s.hearts = progress.hearts
        s.heartsUpdatedAt = progress.heartsUpdatedAt
        s.lastActivityDate = progress.lastActivityDate?.date(atHour: 12, in: .current)
        s.completedLessonIds = Array(progress.completedLessonIds)
        s.earnedMaterials = progress.earnedMaterials
        s.earnedAchievementIds = Array(progress.earnedAchievementIds)
        s.perfectLessonCount = progress.perfectLessonCount
        s.streakFreezeCount = progress.streakFreezeCount
        s.dailyMinutesStudied = progress.dailyMinutesStudied
        s.dailyXpEarned = progress.dailyXpEarned
        s.displayName = profile?.displayName
        s.experience = profile?.experience
        s.goal = profile?.goal
        s.dailyGoalMinutes = profile?.dailyGoalMinutes ?? 20
        s.accountCreatedDate = profile?.accountCreatedDate ?? Date()
        return s
    }

    private func save() {
        persistedState.completedLessonIds = Array(progress.completedLessonIds)
        persistedState.xp = progress.xp
        persistedState.streakDays = progress.streakDays
        persistedState.earnedMaterials = progress.earnedMaterials
        persistedState.hearts = progress.hearts
        persistedState.heartsUpdatedAt = progress.heartsUpdatedAt
        persistedState.lastActivityDate = progress.lastActivityDate?.date(atHour: 12, in: .current)
        persistedState.earnedAchievementIds = Array(progress.earnedAchievementIds)
        persistedState.perfectLessonCount = progress.perfectLessonCount
        persistedState.streakFreezeCount = progress.streakFreezeCount
        persistedState.dailyMinutesStudied = progress.dailyMinutesStudied
        persistedState.dailyXpEarned = progress.dailyXpEarned
        persistedState.displayName = profile?.displayName
        persistedState.experience = profile?.experience
        persistedState.goal = profile?.goal
        persistedState.dailyGoalMinutes = profile?.dailyGoalMinutes ?? 20
        persistedState.accountCreatedDate = profile?.accountCreatedDate ?? Date()
        saveContext(operation: "save_progress")

        mirrorToWidget()

        if let uid = cloudUIDForWrites {
            let snapshot = buildSnapshot()
            Task { await cloudStore.saveUserData(uid: uid, snapshot: snapshot) }
        }
    }

    /// Writes pending changes to disk, reporting failures instead of swallowing them.
    /// A temporary in-memory store keeps its warning: a successful save there still loses data.
    private func saveContext(operation: String) {
        do {
            try modelContext.save()
            if persistenceHealth == .saveFailed {
                persistenceHealth = .healthy
            }
        } catch {
            reportPersistenceError(error, operation)
            if persistenceHealth == .healthy {
                persistenceHealth = .saveFailed
            }
        }
    }

    /// Pushes a small snapshot to the App Group so the widget can render streak/goal without
    /// touching SwiftData or Firestore, then asks WidgetKit to refresh.
    private func mirrorToWidget() {
        BryqoSharedStore.write(
            BryqoWidgetSnapshot(
                streakDays: progress.streakDays,
                dailyXpEarned: progress.dailyXpEarned,
                dailyGoalXp: dailyGoal.xp,
                updatedAt: Date()
            )
        )
        WidgetCenter.shared.reloadAllTimelines()
    }

    // MARK: - Computed Properties

    var hasCompletedOnboarding: Bool { profile != nil }
    /// Google, Apple or e-mail. An anonymous account from an older install doesn't count.
    var hasAccount: Bool { !requiresAccount || authManager.isLinked }
    var completedLessonCount: Int { progress.completedLessonIds.count }
    /// `nil` hands the choice to the system, which also follows its schedule (light by day,
    /// dark at night) and Control Center.
    var preferredColorScheme: ColorScheme? {
        switch appearance {
        case .system: nil
        case .light: .light
        case .dark: .dark
        }
    }

    var level: Level { Level(xp: progress.xp) }

    var isStreakAtRisk: Bool { GamificationRules.isStreakAtRisk(progress, today: today) }

    var dailyGoal: DailyGoal { DailyGoal(minutes: profile?.dailyGoalMinutes) }

    var dailyGoalProgress: Double {
        min(1, Double(progress.dailyXpEarned) / Double(dailyGoal.xp))
    }

    // MARK: - Onboarding

    func completeOnboarding(displayName: String, experience: Experience, goal: LearningGoal, dailyGoal: DailyGoal) {
        profile = OnboardingProfile(
            displayName: DisplayName.sanitize(displayName),
            experience: experience.rawValue,
            goal: goal.rawValue,
            dailyGoalMinutes: dailyGoal.minutes,
            accountCreatedDate: now()
        )
        save()
    }

    func resetOnboarding() {
        profile = nil
        save()
    }

    // MARK: - Lesson

    func isLessonCompleted(_ lesson: Lesson) -> Bool {
        progress.completedLessonIds.contains(lesson.id)
    }

    func canStartLesson(_ lesson: Lesson, in unit: LearningUnit) -> Bool {
        LessonUnlock.canStart(lesson, in: unit, completed: progress.completedLessonIds)
    }

    private var opensAllUnits: Bool { profile?.opensAllUnits == true }

    func isUnitOpen(at index: Int) -> Bool {
        LessonUnlock.isUnitOpen(
            content.units, at: index, completed: progress.completedLessonIds, allUnitsOpen: opensAllUnits
        )
    }

    /// The lesson the last completion opened up, for the map to reveal. Read it with
    /// `takeJustUnlockedLesson()`, so the reveal plays once.
    private(set) var justUnlockedLessonId: String?

    func takeJustUnlockedLesson() -> String? {
        defer { justUnlockedLessonId = nil }
        return justUnlockedLessonId
    }

    func completeLesson(_ lesson: Lesson, mistakeCount: Int = 0) {
        guard !isLessonCompleted(lesson) else { return }

        let before = progress.completedLessonIds
        let outcome = GamificationRules.completeLesson(
            progress, lesson: lesson, mistakeCount: mistakeCount, today: today, now: now()
        )
        progress = outcome.progress
        justUnlockedLessonId = LessonUnlock.newlyUnlocked(
            content.units, before: before, after: progress.completedLessonIds, allUnitsOpen: opensAllUnits
        )
        if let milestone = outcome.streakMilestone {
            pendingStreakMilestone = milestone
            BryqoAnalytics.streakMilestone(days: milestone)
        }
        scheduleReview(lessonId: lesson.id, mistakeCount: mistakeCount)
        save()
        BryqoAnalytics.lessonCompleted(lessonId: lesson.id, xpEarned: lesson.xpReward, perfect: mistakeCount == 0)

        if let uid = cloudUIDForWrites {
            let mc = mistakeCount
            let lessonId = lesson.id
            Task { await cloudStore.saveLessonProgress(uid: uid, lessonId: lessonId, mistakes: mc) }
        }

        if notificationsEnabled {
            notificationManager.cancelAndRescheduleFromTomorrow()
        }
    }

    func loseHearts(_ count: Int = 1) {
        apply { GamificationRules.loseHearts($0, count: count, now: now()) }
    }

    func setNotificationsEnabled(_ enabled: Bool) {
        notificationsEnabled = enabled
        defaults.set(enabled, forKey: "bryqo.notifications.enabled")
        if enabled {
            Task { await scheduleReminderIfAllowed() }
        } else {
            notificationManager.cancel()
        }
    }

    /// Asks for permission and schedules the reminder. If the person says no, the switch goes
    /// back off: a reminder that can never arrive shouldn't look enabled.
    func scheduleReminderIfAllowed() async {
        guard await !notificationManager.requestAndSchedule() else { return }
        notificationsEnabled = false
        defaults.set(false, forKey: "bryqo.notifications.enabled")
    }

    // MARK: - Spaced Repetition (SM-2)

    /// Global lookup of a lesson across every unit — reviews reference lessons by id.
    func lesson(for id: String) -> Lesson? {
        content.lesson(for: id)
    }

    // MARK: - Spaced repetition (SwiftData)

    /// Reviews whose date has arrived, most overdue first. Filtering and sorting run in the store.
    static func dueReviewsDescriptor(at date: Date) -> FetchDescriptor<LessonReview> {
        FetchDescriptor(
            predicate: #Predicate { $0.nextReviewAt <= date },
            sortBy: [SortDescriptor(\.nextReviewAt)]
        )
    }

    /// Lessons whose next review date has arrived, most overdue first.
    func dueReviews(at date: Date = Date()) -> [Lesson] {
        _ = reviewsRevision
        return fetchReviews(Self.dueReviewsDescriptor(at: date)).compactMap { lesson(for: $0.lessonId) }
    }

    /// Counted in the store, without loading the rows.
    var dueReviewCount: Int {
        _ = reviewsRevision
        do {
            return try modelContext.fetchCount(Self.dueReviewsDescriptor(at: Date()))
        } catch {
            reportPersistenceError(error, "count_due_reviews")
            return 0
        }
    }

    /// The review row for one lesson, if it has entered spaced repetition.
    func review(for lessonId: String) -> LessonReview? {
        var descriptor = FetchDescriptor<LessonReview>(predicate: #Predicate { $0.lessonId == lessonId })
        descriptor.fetchLimit = 1
        return fetchReviews(descriptor).first
    }

    /// Updates the SM-2 schedule for a lesson after it is completed or reviewed:
    /// creates its row the first time, updates it afterwards.
    func scheduleReview(lessonId: String, mistakeCount: Int, now: Date = Date()) {
        let existing = review(for: lessonId)
        let next = SM2Scheduler.schedule(
            quality: SM2Scheduler.quality(forMistakes: mistakeCount),
            for: lessonId,
            from: existing?.reviewState,
            now: now
        )
        if let existing {
            existing.apply(next)
        } else {
            modelContext.insert(LessonReview(next))
        }
        reviewsChanged()
    }

    /// Deletes every review row. Completed lessons and XP stay; lessons simply leave the review queue.
    func resetReviews() {
        do {
            try modelContext.delete(model: LessonReview.self)
        } catch {
            reportPersistenceError(error, "delete_reviews")
        }
        reviewsChanged()
        saveContext(operation: "delete_reviews")
    }

    /// Call after editing review rows directly, so views reading review counts refresh.
    func reviewsChanged() {
        reviewsRevision += 1
    }

    private func fetchReviews(_ descriptor: FetchDescriptor<LessonReview>) -> [LessonReview] {
        do {
            return try modelContext.fetch(descriptor)
        } catch {
            reportPersistenceError(error, "fetch_reviews")
            return []
        }
    }

    /// Called when the user finishes a *review* session (a lesson already completed).
    /// Reschedules via SM-2 and awards a small XP bonus, without re-adding to completed lessons.
    func completeReview(_ lesson: Lesson, mistakeCount: Int = 0) {
        scheduleReview(lessonId: lesson.id, mistakeCount: mistakeCount)
        progress = GamificationRules.completeReview(progress, mistakeCount: mistakeCount, today: today)
        save()
        BryqoAnalytics.lessonCompleted(lessonId: lesson.id, xpEarned: mistakeCount == 0 ? GamificationRules.reviewXp : 0, perfect: mistakeCount == 0)
    }

}

enum AppearancePreference: String, CaseIterable, Identifiable {
    case system, light, dark

    var id: Self { self }

    var title: String {
        switch self {
        case .system: "Automático"
        case .light: "Claro"
        case .dark: "Escuro"
        }
    }
}

/// A notification center that schedules nothing: the default for in-memory app states.
private final class NoNotifications: NotificationScheduling {
    func requestAuthorization(options: UNAuthorizationOptions) async throws -> Bool { false }
    func schedule(_ request: UNNotificationRequest) {}
    func removePendingNotificationRequests(withIdentifiers identifiers: [String]) {}
    func pendingNotificationRequests() async -> [UNNotificationRequest] { [] }
}

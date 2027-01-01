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
    @ObservationIgnored let modelContext: ModelContext
    /// Bumped whenever review rows change, so views reading review counts re-render.
    /// SwiftData fetches are not observed by the Observation framework on their own.
    var reviewsRevision = 0
    /// The same for answers, mastery, challenges and trainings.
    var practiceRevision = 0
    /// Unfinished challenges, so that leaving one doesn't lose the code. Only while the app is open.
    @ObservationIgnored var challengeDrafts: [String: [PlacedBlock]] = [:]
    @ObservationIgnored private var persistedState: PersistedUserState
    @ObservationIgnored let notificationManager: BryqoNotificationManager
    /// Sample progress and tests stay out of the real widget.
    @ObservationIgnored private let mirrorsToWidget: Bool
    /// Where the widget or the reminder asked to go. Waits here while the app is still opening.
    var pendingDeepLink: BryqoDeepLink?
    /// Where preferences (track, reminder) are stored.
    @ObservationIgnored let defaults: UserDefaults
    @ObservationIgnored let authManager: BryqoAuthManager
    /// The app only opens with an account. UI tests turn this off: they have no Firebase.
    var requiresAccount = true
    /// UI tests that open the person's own progress skip the question without answering for them.
    var requiresAgeCheck = true
    /// What the profile shows and deletes: Firebase in the app, a made-up account in UI tests.
    @ObservationIgnored var profileAccount: any ProfileAccount
    /// Who sells the subscription. UI tests put a made-up one in its place.
    var subscriptionStore: any SubscriptionStore
    /// The app only opens for subscribers. UI tests that go straight to the tabs turn this off.
    var requiresSubscription = true
    /// Keeps the paywall up while a purchase finishes, so the person sees that it worked.
    var holdsPaywall = false
    /// Lesson catalog: bundled content, replaced by a newer remote catalog when one arrives.
    let content: ContentRepository
    /// Whether the App Store has a newer version.
    let appUpdate: AppUpdateModel
    @ObservationIgnored let cloudStore: any UserCloudStore
    /// Prevents overlapping syncs when launch and "back to foreground" fire close together.
    @ObservationIgnored var isSyncing = false
    /// The open "Excluir conta" sheet. It belongs to the root: the screen that asks for it goes away
    /// halfway, together with the account, and would leave the sheet stuck.
    var accountDeletion: DeleteAccountModel?
    /// Nothing may be written back to the cloud while the account is being deleted.
    @ObservationIgnored var isDeletingAccount = false
    /// The cloud account this session has reconciled with. Writes go to the cloud only after
    /// that: until then local progress may be empty (a reinstall opened offline) and pushing it
    /// would overwrite the real backup. Everything is still saved locally in the meantime.
    @ObservationIgnored var reconciledCloudUID: String?
    /// The signed-in account; injectable so tests can act as a signed-in user.
    @ObservationIgnored private(set) var signedInUID: () -> String? = { nil }

    /// Where local saves are mirrored, or `nil` while the cloud hasn't been reconciled.
    var cloudUIDForWrites: String? {
        guard !isDeletingAccount, let uid = signedInUID(), uid == reconciledCloudUID else { return nil }
        return uid
    }

    var profile: OnboardingProfile?
    var progress = UserProgress()

    /// The track picked on the track map. The current one also depends on what is open:
    /// ask `LessonUnlock.currentTrackId`.
    var selectedTrackId: String? {
        didSet { defaults.set(selectedTrackId, forKey: "bryqo.selectedTrackId") }
    }
    /// What held the person back, from the onboarding. Stays on the device: the paywall uses it
    /// to pick which benefit comes first.
    var learningObstacle: LearningObstacle? {
        didSet { defaults.set(learningObstacle?.rawValue, forKey: "bryqo.learningObstacle") }
    }
    /// Only the answer is kept, and only on the device. The birth date never is.
    var ageCheck = AgeCheck.pending {
        didSet { defaults.set(ageCheck.rawValue, forKey: "bryqo.ageCheck") }
    }
    var notificationsEnabled: Bool = false
    /// The person wants the reminder, but iOS isn't letting the app send it.
    private(set) var isReminderBlocked = false
    /// Whether progress is reaching disk; drives the warning banner.
    private(set) var persistenceHealth: PersistenceHealth = .healthy
    /// The current time; injectable so tests can pick any day.
    @ObservationIgnored let now: () -> Date
    @ObservationIgnored let reportPersistenceError: (Error, String) -> Void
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
        subscriptionStore: (any SubscriptionStore)? = nil,
        content: ContentRepository? = nil,
        avatarStore: AvatarStore? = nil,
        notificationManager: BryqoNotificationManager? = nil,
        defaults: UserDefaults? = nil,
        now: @escaping () -> Date = Date.init
    ) {
        self.now = now
        mirrorsToWidget = !inMemory
        let authManager = BryqoAuthManager(usesStoredSession: !inMemory)
        self.authManager = authManager
        profileAccount = authManager
        #if DEBUG
        self.subscriptionStore = subscriptionStore
            ?? (inMemory ? UnavailableSubscriptionStore() : StoreKitSubscriptionStore())
        #else
        self.subscriptionStore = subscriptionStore ?? UnavailableSubscriptionStore()
        #endif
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
        appUpdate = AppUpdateModel(lookup: inMemory ? nil : AppStoreLookup(client: URLSessionHTTPClient()), now: now)
        self.reportPersistenceError = reportPersistenceError
        self.cloudStore = cloudStore ?? BryqoFirestoreService()
        let schema = Schema(versionedSchema: CurrentBryqoSchema.self)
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

        profile = persistedState.userState.profile
        progress = persistedState.userState.progress

        selectedTrackId = self.defaults.string(forKey: "bryqo.selectedTrackId")
        learningObstacle = self.defaults.string(forKey: "bryqo.learningObstacle").flatMap(LearningObstacle.init)
        ageCheck = self.defaults.string(forKey: "bryqo.ageCheck").flatMap(AgeCheck.init) ?? .pending
        notificationsEnabled = self.defaults.bool(forKey: "bryqo.notifications.enabled")

        appBecameActive()

        // Set last: the default captures self, which needs every stored property initialized.
        self.signedInUID = signedInUID ?? { authManager.currentUID }
    }

    // MARK: - New day

    /// Everything that depends on the day, for when the app comes back to the foreground.
    func appBecameActive() {
        apply(upToDate)
        mirrorToWidget()
        updateReminder()
    }

    /// The progress as it stands now: a new day, the missed ones and the hearts recovered.
    func upToDate(_ progress: UserProgress) -> UserProgress {
        let sinceLastDay = GamificationRules.applyStreakDecay(
            GamificationRules.startNewDayIfNeeded(progress, today: today), today: today
        )
        return GamificationRules.applyHeartRegeneration(sinceLastDay, now: now())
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

    /// Back to the Brix.
    func removeAvatar() async {
        avatarImage = nil
        await avatarStore.remove()
    }

    var userState: UserState { UserState(profile: profile, progress: progress) }

    func save() {
        saveOnDevice()
        if let uid = cloudUIDForWrites { cloudStore.save(userState, uid: uid) }
    }

    func saveOnDevice() {
        persistedState.apply(userState)
        saveContext(operation: "save_progress")
        mirrorToWidget()
        updateReminder()
    }

    /// Writes pending changes to disk, reporting failures instead of swallowing them.
    /// A temporary in-memory store keeps its warning: a successful save there still loses data.
    func saveContext(operation: String) {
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

    /// Pushes a small snapshot to the App Group so the widget can render without touching SwiftData
    /// or Firestore, then asks WidgetKit to redraw if something in it changed.
    func mirrorToWidget() {
        guard mirrorsToWidget, BryqoSharedStore.write(widgetSnapshot) else { return }
        WidgetCenter.shared.reloadAllTimelines()
    }

    var widgetSnapshot: BryqoWidgetSnapshot {
        let byDate = FetchDescriptor<LessonReview>(sortBy: [SortDescriptor(\.nextReviewAt)])
        return BryqoWidgetSnapshot(
            hasStarted: hasCompletedOnboarding,
            streakDays: progress.streakDays,
            streakFreezeCount: progress.streakFreezeCount,
            lastActivityDate: progress.lastActivityDate,
            dailyXp: progress.dailyXpEarned,
            xpDay: today,
            goalXp: dailyGoal.xp,
            reviewDates: fetchReviews(byDate).filter { lesson(for: $0.lessonId) != nil }.map(\.nextReviewAt)
        )
    }

    // MARK: - Computed Properties

    var isAdult: Bool { !requiresAgeCheck || ageCheck == .adult }
    var hasCompletedOnboarding: Bool { profile != nil }
    /// Google, Apple or e-mail. An anonymous account from an older install doesn't count.
    var hasAccount: Bool { !requiresAccount || authManager.isLinked }
    /// `nil` while the store hasn't answered yet.
    var isSubscribed: Bool? {
        guard requiresSubscription else { return true }
        return holdsPaywall ? false : subscriptionStore.status?.isActive
    }
    var completedLessonCount: Int { progress.completedLessonIds.count }
    var level: Level { Level(xp: progress.xp) }

    var isStreakAtRisk: Bool { GamificationRules.isStreakAtRisk(progress, today: today) }

    var dailyGoal: DailyGoal { DailyGoal(minutes: profile?.dailyGoalMinutes) }

    var dailyGoalProgress: Double {
        min(1, Double(progress.dailyXpEarned) / Double(dailyGoal.xp))
    }

    // MARK: - Onboarding

    func completeOnboarding(
        displayName: String, experience: Experience, goal: LearningGoal,
        obstacle: LearningObstacle? = nil, dailyGoal: DailyGoal
    ) {
        learningObstacle = obstacle
        profile = OnboardingProfile(
            displayName: DisplayName.sanitize(displayName),
            experience: experience.rawValue,
            goal: goal.rawValue,
            dailyGoalMinutes: dailyGoal.minutes,
            accountCreatedDate: now()
        )
        save()
    }

    /// An empty name changes nothing.
    func rename(to name: String) {
        guard !name.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty else { return }
        profile?.displayName = DisplayName.sanitize(name)
        save()
    }

    func resetOnboarding() {
        profile = nil
        learningObstacle = nil
        save()
    }

    // MARK: - Lesson

    func isLessonCompleted(_ lesson: Lesson) -> Bool {
        progress.completedLessonIds.contains(lesson.id)
    }

    func canStartLesson(_ lesson: Lesson, in unit: LearningUnit) -> Bool {
        LessonUnlock.canStart(lesson, in: unit, completed: progress.completedLessonIds)
    }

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

    /// - Returns: the XP earned; repeating a completed lesson gives none.
    @discardableResult
    func completeLesson(_ lesson: Lesson, mistakeCount: Int = 0) -> Int {
        guard !isLessonCompleted(lesson) else { return 0 }

        let before = progress.completedLessonIds
        let outcome = GamificationRules.completeLesson(
            progress, lesson: lesson, mistakeCount: mistakeCount, today: today, now: now()
        )
        progress = outcome.progress
        justUnlockedLessonId = LessonUnlock.newlyUnlocked(
            content.units, before: before, after: progress.completedLessonIds, allUnitsOpen: opensAllUnits
        )
        celebrate(outcome.streakMilestone)
        scheduleReview(lessonId: lesson.id, mistakeCount: mistakeCount)
        save()
        BryqoAnalytics.lessonCompleted(lessonId: lesson.id, xpEarned: lesson.xpReward, perfect: mistakeCount == 0)

        if let uid = cloudUIDForWrites {
            cloudStore.saveLessonProgress(lessonId: lesson.id, mistakes: mistakeCount, uid: uid)
        }

        return lesson.xpReward
    }

    func celebrate(_ streakMilestone: Int?) {
        guard let streakMilestone else { return }
        pendingStreakMilestone = streakMilestone
        BryqoAnalytics.streakMilestone(days: streakMilestone)
    }

    /// Studying today moves the reminder to tomorrow; losing the streak leaves nothing to remind of.
    private func updateReminder() {
        guard notificationsEnabled else { return }
        notificationManager.reschedule(for: progress)
    }

    /// Once, and only when there is a streak to keep.
    var shouldOfferReminder: Bool {
        !notificationsEnabled && progress.streakDays > 0 && !defaults.bool(forKey: Self.reminderOfferedKey)
    }

    func reminderWasOffered() {
        defaults.set(true, forKey: Self.reminderOfferedKey)
    }

    static let reminderOfferedKey = "bryqo.reminder.offered"

    func loseHearts(_ count: Int = 1) {
        apply { GamificationRules.loseHearts($0, count: count, now: now()) }
    }

    func setNotificationsEnabled(_ enabled: Bool) {
        notificationsEnabled = enabled
        isReminderBlocked = false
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
        if await notificationManager.requestPermission() {
            // It may have been turned off while iOS was asking.
            updateReminder()
            return
        }
        notificationsEnabled = false
        isReminderBlocked = true
        defaults.set(false, forKey: "bryqo.notifications.enabled")
    }

    // MARK: - Content

    /// Global lookup of a lesson across every unit — reviews reference lessons by id.
    func lesson(for id: String) -> Lesson? {
        content.lesson(for: id)
    }

    /// Called when the user finishes a *review* session (a lesson already completed).
    /// Reschedules via SM-2 and awards a small XP bonus, without re-adding to completed lessons.
    /// - Returns: the XP earned.
    @discardableResult
    func completeReview(_ lesson: Lesson, mistakeCount: Int = 0) -> Int {
        scheduleReview(lessonId: lesson.id, mistakeCount: mistakeCount)
        progress = GamificationRules.completeReview(progress, mistakeCount: mistakeCount, today: today)
        save()
        let xp = mistakeCount == 0 ? GamificationRules.reviewXp : 0
        BryqoAnalytics.lessonCompleted(lessonId: lesson.id, xpEarned: xp, perfect: mistakeCount == 0)
        return xp
    }
}

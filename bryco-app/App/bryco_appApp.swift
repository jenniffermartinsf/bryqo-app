import BryqoDomain
import SwiftData
import SwiftUI
import FirebaseCore
import UserNotifications

@main
struct bryco_appApp: App {
    @State private var appState: BryqoAppState
    @Environment(\.scenePhase) private var scenePhase
    private let reminderTap: ReminderTapHandler

    /// UI tests that start on the tabs go straight to them.
    private let showsSplash: Bool

    init() {
        FirebaseApp.configure()
        var showsSplash = true
        #if DEBUG
        // UI tests: `-BryqoFreshOnboarding` opens like a new install, and `-BryqoSampleProgress` with
        // two lessons done. Neither saves anything.
        let arguments = ProcessInfo.processInfo.arguments
        let hasSampleProgress = arguments.contains("-BryqoSampleProgress")
        let appState = hasSampleProgress
            ? BryqoAppState(inMemory: true, cloudStore: SampleCloudStore(), signedInUID: { SampleAccount.uid })
            : BryqoAppState(inMemory: arguments.contains("-BryqoFreshOnboarding"))
        // Screenshots and UI tests: `-BryqoSkipOnboarding` starts on the tabs with a sample profile.
        if arguments.contains("-BryqoSkipOnboarding") {
            showsSplash = false
            appState.requiresAccount = false
            // `-BryqoReminderOffer` keeps the offer that follows a lesson.
            if !arguments.contains("-BryqoReminderOffer") { appState.reminderWasOffered() }
            // `-BryqoUpdateOffer` opens as if the App Store had a newer version, splash included.
            if arguments.contains("-BryqoUpdateOffer") {
                showsSplash = true
                appState.appUpdate.offerSample()
            }
            if hasSampleProgress {
                appState.ageCheck = .adult
                appState.profileAccount = SampleAccount()
                // `-BryqoSubscription inactive`, `expired` or `pending` opens on the paywall, and
                // `storekit` uses Xcode's store.
                let situation = UserDefaults.standard.string(forKey: "BryqoSubscription")
                appState.subscriptionStore = situation == "storekit"
                    ? StoreKitSubscriptionStore() : SampleSubscriptionStore(situation: situation)
            } else {
                appState.requiresAgeCheck = false
                appState.requiresSubscription = false
            }
            if appState.profile == nil {
                appState.completeOnboarding(
                    displayName: "Jenni", experience: .neverCoded, goal: .solidFoundation, dailyGoal: .regular
                )
            }
            if hasSampleProgress {
                appState.content.units.first?.lessons.prefix(2).forEach { appState.completeLesson($0) }
            }
        }
        #else
        let appState = BryqoAppState()
        #endif
        self.showsSplash = showsSplash
        reminderTap = ReminderTapHandler { appState.pendingDeepLink = .learn }
        UNUserNotificationCenter.current().delegate = reminderTap
        _appState = State(wrappedValue: appState)
    }

    var body: some Scene {
        WindowGroup {
            ContentView(appState: appState)
                .splash(isEnabled: showsSplash)
                .modelContainer(appState.modelContainer)
                .onChange(of: appState.ageCheck, initial: true) { _, check in
                    BryqoAnalytics.setCollection(enabled: check == .adult)
                }
                .task {
                    // Back online: resume a content fetch that failed for lack of connection.
                    for await isOnline in ConnectivityMonitor.updates() where isOnline {
                        await appState.content.connectionRestored()
                    }
                }
                .task {
                    async let content: Void = appState.content.refresh()
                    async let cloud: Void = appState.syncWithCloud()
                    async let update: Void = appState.appUpdate.check()
                    _ = await (content, cloud, update)
                }
        }
        .onChange(of: scenePhase) { _, phase in
            guard phase == .active else { return }
            Task { await appState.syncWithCloud() }
            Task { await appState.content.refresh() }
            Task { await appState.subscriptionStore.refresh() }
            Task { await appState.appUpdate.check() }
            appState.appBecameActive()
        }
    }
}

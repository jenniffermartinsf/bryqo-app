import BryqoDomain
import SwiftUI

struct MainTabView: View {
    let appState: BryqoAppState
    @State private var router = AppRouter()

    var body: some View {
        // The system tab bar: Liquid Glass on iPhone, a top bar that can become a sidebar on iPad.
        TabView(selection: $router.selectedTab) {
            ForEach(BryqoTab.allCases) { tab in
                Tab(value: tab) {
                    view(for: tab)
                        .background(BryqoTheme.background)
                        .toolbarVisibility(router.hidesTabBar ? .hidden : .visible, for: .tabBar)
                } label: {
                    Label {
                        Text(tab.rawValue)
                    } icon: {
                        tab.icon
                    }
                }
            }
        }
        .tabViewStyle(.sidebarAdaptable)
        .tint(BryqoTheme.primary)
        .onChange(of: appState.pendingDeepLink, initial: true) { _, link in
            guard let link else { return }
            router.open(link)
            appState.pendingDeepLink = nil
        }
        .overlay {
            // After the lesson's own ending, not over it.
            if let milestone = appState.pendingStreakMilestone, !router.hidesTabBar {
                StreakMilestoneView(days: milestone) {
                    withAnimation(.easeOut(duration: 0.3)) {
                        appState.pendingStreakMilestone = nil
                    }
                }
                .transition(.opacity)
            }
        }
        .animation(.easeOut(duration: 0.3), value: appState.pendingStreakMilestone != nil && !router.hidesTabBar)
        .offersAppUpdate(appState.appUpdate, isBusy: router.hidesTabBar || appState.pendingStreakMilestone != nil)
        .task {
            // Check heart regeneration and midnight every minute while the app is active
            while !Task.isCancelled {
                try? await Task.sleep(for: .seconds(60))
                appState.startNewDayIfNeeded()
                appState.applyHeartRegeneration()
            }
        }
    }

    @ViewBuilder
    private func view(for tab: BryqoTab) -> some View {
        switch tab {
        case .valley:
            ValleyView(appState: appState, router: router)
        case .learn:
            LearnView(appState: appState, router: router)
        case .backpack:
            BackpackView(appState: appState, router: router)
        case .achievements:
            AchievementsView(appState: appState)
        case .profile:
            ProfileView(appState: appState)
        }
    }
}

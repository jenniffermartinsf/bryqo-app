import BryqoDomain
import GoogleSignIn
import SwiftUI

struct ContentView: View {
    @Bindable var appState: BryqoAppState

    /// "Já tenho conta" in the onboarding: signs in first, and the account's backup may bring
    /// the profile that skips the questions.
    @State private var wantsToSignIn = false

    private var showsEntry: Bool {
        wantsToSignIn || (appState.hasCompletedOnboarding && !appState.hasAccount)
    }

    var body: some View {
        Group {
            if !appState.isAdult {
                AgeView(appState: appState)
                    .transition(.opacity)
            } else if showsEntry {
                EntryView(model: makeEntryModel(), onBack: wantsToSignIn ? { wantsToSignIn = false } : nil)
                    .offersAppUpdate(appState.appUpdate, isBusy: false)
                    .transition(.opacity)
            } else if appState.hasCompletedOnboarding {
                // The account comes before the price: the purchase is born tied to it.
                switch appState.isSubscribed {
                case true?: MainTabView(appState: appState).transition(.opacity)
                case false?: PaywallView(appState: appState).transition(.opacity)
                case nil: BryqoTheme.background.ignoresSafeArea()
                }
            } else {
                OnboardingView(
                    appState: appState,
                    suggestedName: appState.authManager.displayName,
                    onSignIn: appState.hasAccount ? nil : { wantsToSignIn = true }
                )
            }
        }
        // Shown on every screen, onboarding included: a store that fails to open looks like
        // a brand-new install, which is exactly when the user needs to know.
        .safeAreaInset(edge: .top, spacing: 0) {
            if let message = appState.persistenceHealth.bannerMessage {
                PersistenceBanner(message: message)
                    .padding(.horizontal, BryqoTheme.Spacing.lg)
                    .padding(.bottom, BryqoTheme.Spacing.sm)
                    .transition(.move(edge: .top).combined(with: .opacity))
            }
        }
        .animation(.easeOut(duration: 0.25), value: appState.persistenceHealth)
        .animation(.easeOut(duration: 0.3), value: showsEntry)
        .animation(.easeOut(duration: 0.3), value: appState.isAdult)
        .animation(.easeOut(duration: 0.3), value: appState.isSubscribed)
        .sheet(item: $appState.accountDeletion) { DeleteAccountView(model: $0) }
        .sensoryFeedback(.success, trigger: appState.hasAccount) { _, hasAccount in hasAccount }
        // Google's page giving control back after the sign-in, or the widget. It listens here because
        // the tabs may not be on screen yet when the app opens from a tap.
        .onOpenURL { url in
            guard !GIDSignIn.sharedInstance.handle(url), let link = BryqoDeepLink(url: url) else { return }
            appState.pendingDeepLink = link
        }
        .tint(BryqoTheme.primary)
        // The valley is always at night, status bar and keyboard included.
        .preferredColorScheme(.dark)
    }

    private func makeEntryModel() -> EntryModel {
        EntryModel(
            account: appState.authManager,
            displayName: appState.profile?.displayName,
            defaults: appState.defaults,
            syncWithCloud: { await appState.syncWithCloud() },
            onSignedIn: { wantsToSignIn = false }
        )
    }
}

#Preview {
    ContentView(appState: BryqoAppState())
}

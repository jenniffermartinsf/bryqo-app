import BryqoDomain
import GoogleSignIn
import SwiftUI

struct ContentView: View {
    let appState: BryqoAppState

    /// "Já tenho conta" in the onboarding: signs in first, and the account's backup may bring
    /// the profile that skips the questions.
    @State private var wantsToSignIn = false

    private var showsEntry: Bool {
        wantsToSignIn || (appState.hasCompletedOnboarding && !appState.hasAccount)
    }

    var body: some View {
        Group {
            if showsEntry {
                EntryView(model: makeEntryModel(), onBack: wantsToSignIn ? { wantsToSignIn = false } : nil)
                    .transition(.opacity)
            } else if appState.hasCompletedOnboarding {
                MainTabView(appState: appState)
            } else {
                OnboardingView(appState: appState, onSignIn: appState.hasAccount ? nil : { wantsToSignIn = true })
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
        .sensoryFeedback(.success, trigger: appState.hasAccount) { _, hasAccount in hasAccount }
        // Returns control to Google Sign-In after the user signs in on Google's page.
        .onOpenURL { url in
            GIDSignIn.sharedInstance.handle(url)
        }
        .tint(BryqoTheme.forest)
        // The entry screens are always at night, status bar and keyboard included.
        .preferredColorScheme(showsEntry ? .dark : appState.preferredColorScheme)
    }

    private func makeEntryModel() -> EntryModel {
        EntryModel(
            account: appState.authManager,
            displayName: appState.profile?.displayName,
            syncWithCloud: { await appState.syncWithCloud() },
            onSignedIn: { wantsToSignIn = false }
        )
    }
}

#Preview {
    ContentView(appState: BryqoAppState())
}

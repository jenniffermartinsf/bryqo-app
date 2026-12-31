import SwiftUI

/// A challenge opened from the workshop: finishing or leaving goes back to it.
struct ChallengeScreen: View {
    let appState: BryqoAppState
    let challengeId: String

    @Environment(\.dismiss) private var dismiss

    var body: some View {
        ChallengeView(appState: appState, challengeId: challengeId, onClose: { dismiss() }, onFinish: { _, _ in dismiss() })
    }
}

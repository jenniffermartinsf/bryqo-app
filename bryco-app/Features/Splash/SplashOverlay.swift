import SwiftUI

/// Covers the app with the splash until it finishes.
///
/// The app is already there underneath, so a link that opened it (the widget's, for one) reaches
/// the screen that handles it. The state lives as long as the window: coming back from the
/// background does not play the opening again.
private struct SplashOverlay: ViewModifier {
    @State var isShown: Bool
    /// Until the last frame of its fade, when `isShown` is already false.
    @State var coversApp: Bool

    func body(content: Content) -> some View {
        content
            .accessibilityHidden(isShown)
            .environment(\.isSplashShown, coversApp)
            .overlay {
                if isShown {
                    SplashView {
                        withAnimation(.easeInOut(duration: 0.4)) { isShown = false } completion: { coversApp = false }
                    }
                    .transition(.opacity)
                }
            }
    }
}

extension EnvironmentValues {
    /// Sheets open above the splash, so whoever wants to show one on its own waits for it.
    @Entry var isSplashShown = false
}

extension View {
    func splash(isEnabled: Bool = true) -> some View {
        modifier(SplashOverlay(isShown: isEnabled, coversApp: isEnabled))
    }
}

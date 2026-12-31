import SwiftUI

/// Covers the app with the splash until it finishes.
///
/// The app is already there underneath, so a link that opened it (the widget's, for one) reaches
/// the screen that handles it. The state lives as long as the window: coming back from the
/// background does not play the opening again.
private struct SplashOverlay: ViewModifier {
    @State var isShown: Bool

    func body(content: Content) -> some View {
        content
            .accessibilityHidden(isShown)
            .overlay {
                if isShown {
                    SplashView {
                        withAnimation(.easeInOut(duration: 0.4)) { isShown = false }
                    }
                    .transition(.opacity)
                }
            }
    }
}

extension View {
    func splash(isEnabled: Bool = true) -> some View {
        modifier(SplashOverlay(isShown: isEnabled))
    }
}

import SwiftUI

extension View {
    /// Turns off the gestures that leave a pushed screen (edge swipe, drag down and pinch), so
    /// the only way out is its own button, which can ask first. SwiftUI has no modifier for it:
    /// `interactiveDismissDisabled` covers sheets, not pushes.
    func swipeBackLocked(_ isLocked: Bool) -> some View {
        background { SwipeBackLock(isLocked: isLocked).accessibilityHidden(true) }
    }
}

private struct SwipeBackLock: UIViewControllerRepresentable {
    let isLocked: Bool

    func makeUIViewController(context: Context) -> Controller { Controller() }

    func updateUIViewController(_ controller: Controller, context: Context) {
        controller.isLocked = isLocked
    }

    final class Controller: UIViewController {
        var isLocked = false {
            didSet { apply(isLocked) }
        }

        override func viewDidAppear(_ animated: Bool) {
            super.viewDidAppear(animated)
            apply(isLocked)
        }

        override func viewWillDisappear(_ animated: Bool) {
            super.viewWillDisappear(animated)
            // The navigation controller's gestures are shared with the other screens.
            apply(false)
        }

        private func apply(_ isLocked: Bool) {
            guard let navigation = navigationController else { return }
            var gestures = [navigation.interactivePopGestureRecognizer, navigation.interactiveContentPopGestureRecognizer]
                .compactMap(\.self)
            // The zoom transition puts its own drag and pinch on the pushed screen.
            var screen: UIViewController? = self
            while let current = screen, current.parent !== navigation { screen = current.parent }
            gestures += (screen?.view.gestureRecognizers ?? []).filter {
                $0 is UIPanGestureRecognizer || $0 is UIPinchGestureRecognizer
            }
            for gesture in gestures { gesture.isEnabled = !isLocked }
        }
    }
}

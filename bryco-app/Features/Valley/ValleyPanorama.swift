import SwiftUI

/// The diorama from one edge of the screen to the other, melting into the background below.
struct ValleyPanorama: View {
    let project: ValleyProject

    /// Width of the picture for each point of height.
    private static let artRatio = 350.0 / 256.0
    /// On wide screens the picture is taller than its place: this is the height that meets the bottom,
    /// just below Brix's feet.
    private static let ground = 0.9

    /// Tall enough for Brix to clear the header, short enough to leave the screen to the text.
    static func height(in screen: CGSize, perWidth: Double, share: Double = 0.5) -> CGFloat {
        min(screen.width * perWidth, max(screen.height * share, 300))
    }

    var body: some View {
        GeometryReader { proxy in
            let size = proxy.size
            let artHeight = max(size.height, size.width / Self.artRatio)
            let artWidth = artHeight * Self.artRatio
            // In a tall, narrow place, such as beside the page, he is the one who has to fit.
            let shift = size.height > size.width * 1.25 ? 0.47 : 0.27
            ValleyDiorama(project: project)
                .frame(width: artWidth, height: artHeight)
                // Brix is on the left: a picture wider than the screen loses more of its right side.
                .offset(x: (artWidth - size.width) * shift, y: min(0, max(size.height - artHeight, size.height - artHeight * Self.ground)))
                .frame(width: size.width, height: size.height, alignment: .top)
                .clipped()
        }
        .overlay {
            LinearGradient(
                stops: [
                    .init(color: BryqoTheme.background.opacity(0.55), location: 0),
                    .init(color: BryqoTheme.background.opacity(0), location: 0.34),
                    .init(color: BryqoTheme.background.opacity(0), location: 0.6),
                    .init(color: BryqoTheme.background.opacity(0.8), location: 0.84),
                    .init(color: BryqoTheme.background, location: 1),
                ],
                startPoint: .top, endPoint: .bottom
            )
        }
    }
}

/// For a scroll that starts with a scene under the status bar: once the scene is gone, the text must
/// not run under the clock.
struct StatusBarCover: ViewModifier {
    let height: CGFloat
    let sceneHeight: CGFloat

    @State private var isPastScene = false

    func body(content: Content) -> some View {
        content
            .onScrollGeometryChange(for: Bool.self) { $0.contentOffset.y > sceneHeight / 2 } action: { isPastScene = $1 }
            .overlay(alignment: .top) {
                BryqoTheme.background
                    .frame(height: height)
                    .opacity(isPastScene ? 1 : 0)
                    .animation(.easeOut(duration: 0.2), value: isPastScene)
                    .ignoresSafeArea(edges: .top)
                    .allowsHitTesting(false)
            }
    }
}

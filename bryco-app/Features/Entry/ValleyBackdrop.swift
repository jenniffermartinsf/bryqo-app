import SwiftUI

/// The valley at night with Brix by the dam. A dark scrim over the lower half keeps the forest
/// visible behind the buttons.
struct ValleyBackdrop: View {
    @Environment(\.dynamicTypeSize) private var dynamicTypeSize

    /// Height of the picture for each point of width.
    private static let artRatio = 915.0 / 413.0
    /// Where Brix and the dam sit in the picture, from the top.
    private static let brixCenter = 0.31

    var body: some View {
        GeometryReader { proxy in
            let size = proxy.size
            let artWidth = max(size.width, size.height / Self.artRatio)
            let artHeight = artWidth * Self.artRatio

            ZStack(alignment: .top) {
                EntryPalette.night

                Image(decorative: "EntryValley")
                    .resizable()
                    .frame(width: artWidth, height: artHeight)
                    .offset(y: artOffset(artHeight: artHeight, screenHeight: size.height))
                    .frame(width: size.width, height: size.height, alignment: .top)
                    .clipped()

                Fireflies()

                scrim
                    .frame(height: size.height * 0.54)
                    .frame(maxHeight: .infinity, alignment: .bottom)

                // The buttons move to the right of Brix.
                if size.isWide {
                    LinearGradient(
                        stops: [
                            .init(color: EntryPalette.scrim.opacity(0), location: 0.3),
                            .init(color: EntryPalette.scrim.opacity(0.85), location: 0.55),
                        ],
                        startPoint: .leading, endPoint: .trailing
                    )
                }
            }
            // The largest text sizes push the buttons over the picture: dim it so they stay readable.
            .overlay(EntryPalette.night.opacity(dynamicTypeSize.isAccessibilitySize ? 0.7 : 0))
        }
        .ignoresSafeArea()
        .accessibilityHidden(true)
    }

    private var scrim: some View {
        LinearGradient(
            stops: [
                .init(color: EntryPalette.scrim.opacity(0), location: 0),
                .init(color: EntryPalette.scrim.opacity(0.55), location: 0.5),
                .init(color: EntryPalette.scrim.opacity(0.9), location: 1)
            ],
            startPoint: .top, endPoint: .bottom
        )
    }

    /// Zero on iPhone, where the picture fits. On wider screens it's taller than the screen, so
    /// it slides up just enough to keep Brix in view.
    private func artOffset(artHeight: Double, screenHeight: Double) -> Double {
        let centered = screenHeight * 0.45 - artHeight * Self.brixCenter
        return max(screenHeight - artHeight, min(0, centered))
    }
}

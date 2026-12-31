import SwiftUI

/// The app's single progress bar: a rounded track with an animated fill.
///
/// Used by lessons, the learning path, achievements and the valley, so every progress
/// indicator shares the same shape, animation and accessibility behavior. Progress is water.
struct BryqoProgressBar: View {
    let progress: Double
    var tint: Color = BryqoTheme.river
    var height: CGFloat = 12
    var accessibilityLabel: String = "Progresso"

    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    private var clampedProgress: Double { max(0, min(1, progress)) }

    var body: some View {
        GeometryReader { geometry in
            ZStack(alignment: .leading) {
                Capsule()
                    .fill(BryqoTheme.track)

                Capsule()
                    .fill(tint)
                    // Never narrower than a dot, so an empty bar still shows where it starts.
                    .frame(width: max(height, geometry.size.width * clampedProgress))
            }
        }
        .frame(height: height)
        .animation(reduceMotion ? nil : .spring(response: 0.5, dampingFraction: 0.8), value: clampedProgress)
        .accessibilityElement()
        .accessibilityLabel(accessibilityLabel)
        .accessibilityValue("\(Int((clampedProgress * 100).rounded()))%")
    }
}

#Preview {
    VStack(spacing: 20) {
        BryqoProgressBar(progress: 0)
        BryqoProgressBar(progress: 0.4)
        BryqoProgressBar(progress: 1, tint: BryqoTheme.sun, height: 8)
    }
    .padding()
}

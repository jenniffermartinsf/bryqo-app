import BryqoDomain
import SwiftUI

struct HeartsView: View {
    let hearts: Int

    @Environment(\.dynamicTypeSize) private var dynamicTypeSize

    private static let empty = Color(hex: 0x4A524A)

    var body: some View {
        Group {
            // Five hearts grow five times as text grows and squeezed the progress bar beside them
            // to 12 pt at the largest size. From XXXL up, one heart and a count say the same thing.
            if dynamicTypeSize >= .xxxLarge {
                HStack(spacing: BryqoTheme.Spacing.xs) {
                    Image(systemName: "heart.fill")
                        .foregroundStyle(hearts > 0 ? BryqoTheme.coral : Self.empty)
                    Text("\(hearts)")
                        .foregroundStyle(BryqoTheme.textPrimary)
                        .contentTransition(.numericText())
                }
                .font(.headline)
                .fixedSize()
            } else {
                HStack(spacing: 3) {
                    ForEach(0..<UserProgress.maxHearts, id: \.self) { index in
                        Image(systemName: "heart.fill")
                            .foregroundStyle(index < hearts ? BryqoTheme.coral : Self.empty)
                            .symbolEffect(.bounce, value: index == hearts ? hearts : -1)
                    }
                }
                .font(.subheadline)
            }
        }
        .animation(.easeOut(duration: 0.3), value: hearts)
        // VoiceOver reads a single "Vidas: N de 5" instead of five separate hearts.
        .accessibilityElement(children: .ignore)
        .accessibilityLabel("Vidas")
        .accessibilityValue("\(hearts) de \(UserProgress.maxHearts)")
    }
}

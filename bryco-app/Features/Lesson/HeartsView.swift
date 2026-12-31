import BryqoDomain
import SwiftUI

/// The hearts left: one heart and the count.
struct HeartsView: View {
    let hearts: Int

    var body: some View {
        HStack(spacing: BryqoTheme.Spacing.xs) {
            Image(systemName: "heart.fill")
                .foregroundStyle(hearts > 0 ? BryqoTheme.coral : BryqoTheme.stone)
                .symbolEffect(.bounce, value: hearts)
            Text(hearts, format: .number)
                .foregroundStyle(BryqoTheme.textPrimary)
                .contentTransition(.numericText())
        }
        .font(.headline.monospacedDigit())
        .fixedSize()
        .animation(.easeOut(duration: 0.3), value: hearts)
        .accessibilityElement(children: .ignore)
        .accessibilityLabel("Vidas")
        .accessibilityValue("\(hearts) de \(UserProgress.maxHearts)")
    }
}

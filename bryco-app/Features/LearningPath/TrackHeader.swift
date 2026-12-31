import SwiftUI

/// The current track, always in sight, and the XP. Tapping the name opens the river with every track.
struct TrackHeader: View {
    let title: String
    let xp: Int
    /// `nil` with a single track: there is nothing to choose.
    let onTap: (() -> Void)?

    var body: some View {
        BryqoAdaptiveStack(spacing: BryqoTheme.Spacing.md) {
            name.frame(maxWidth: .infinity, alignment: .leading)
            Label {
                Text(xp, format: .number)
                    .foregroundStyle(BryqoTheme.textPrimary)
                    .contentTransition(.numericText())
            } icon: {
                Image(systemName: "star.fill").foregroundStyle(BryqoTheme.sun)
            }
            .font(.headline.monospacedDigit())
            .fixedSize()
            .accessibilityElement(children: .ignore)
            .accessibilityLabel("\(xp) pontos de experiência")
        }
        .padding(.horizontal, BryqoTheme.Spacing.xl)
        .padding(.vertical, BryqoTheme.Spacing.xs)
        .bryqoReadableWidth()
        .background(BryqoTheme.background)
    }

    @ViewBuilder
    private var name: some View {
        if let onTap {
            Button(action: onTap) {
                HStack(spacing: BryqoTheme.Spacing.sm) {
                    text
                    Image(systemName: "chevron.down")
                        .font(.subheadline.bold())
                        .foregroundStyle(BryqoTheme.textSecondary)
                }
                .frame(minHeight: 44)
                .contentShape(.rect)
            }
            .buttonStyle(PressScaleButtonStyle())
            .accessibilityElement(children: .combine)
            .accessibilityHint("Trocar de trilha")
        } else {
            text.frame(minHeight: 44)
        }
    }

    private var text: some View {
        Text(title)
            .font(.title3.bold())
            .foregroundStyle(BryqoTheme.textPrimary)
            .multilineTextAlignment(.leading)
    }
}

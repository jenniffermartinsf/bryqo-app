import SwiftUI

/// Back, the progress bar and "3/10".
struct OnboardingTopBar: View {
    let step: OnboardingStep
    let onBack: () -> Void

    var body: some View {
        let count = OnboardingStep.allCases.count
        HStack(spacing: BryqoTheme.Spacing.md) {
            Button(action: onBack) {
                Image(systemName: "chevron.left")
                    .bryqoFont(16, weight: .semibold)
                    .foregroundStyle(BryqoTheme.textPrimary)
                    .frame(width: 44, height: 44)
                    .contentShape(.rect)
            }
            .buttonStyle(PressScaleButtonStyle())
            .accessibilityLabel("Voltar")

            BryqoProgressBar(
                progress: Double(step.number) / Double(count),
                tint: BryqoTheme.primary,
                height: 6,
                accessibilityLabel: "Passo \(step.number) de \(count)"
            )

            Text(verbatim: "\(step.number)/\(count)")
                .font(.footnote.monospacedDigit())
                .foregroundStyle(BryqoTheme.textSecondary)
                .accessibilityHidden(true)
        }
        // The bar only has room for so much text; VoiceOver reads the step in full.
        .dynamicTypeSize(...DynamicTypeSize.accessibility1)
        .padding(.horizontal, BryqoTheme.Spacing.lg)
        .padding(.vertical, 6)
    }
}

/// A step's content: in the middle of the screen when it fits, scrolling when it doesn't.
struct OnboardingStepBody<Content: View>: View {
    var alignment: HorizontalAlignment = .leading
    @ViewBuilder let content: Content

    var body: some View {
        ScrollView {
            VStack(alignment: alignment, spacing: 0) { content }
                .frame(maxWidth: .infinity, alignment: Alignment(horizontal: alignment, vertical: .center))
                .padding(.horizontal, BryqoTheme.Spacing.xl)
                .padding(.vertical, BryqoTheme.Spacing.lg)
                .bryqoReadableWidth()
        }
        .defaultScrollAnchor(.center, for: .alignment)
        .scrollBounceBehavior(.basedOnSize)
        .scrollDismissesKeyboard(.interactively)
    }
}

struct OnboardingTitle: View {
    let text: String

    var body: some View {
        Text(text)
            .bryqoFont(30, relativeTo: .title, weight: .heavy)
            .foregroundStyle(BryqoTheme.textPrimary)
            // The largest size at which the longest words still fit the line.
            .dynamicTypeSize(...DynamicTypeSize.accessibility3)
            .fixedSize(horizontal: false, vertical: true)
            .accessibilityAddTraits(.isHeader)
    }
}

struct OnboardingDescription: View {
    let text: String

    var body: some View {
        Text(text)
            .font(.subheadline)
            .foregroundStyle(OnboardingPalette.body)
            .fixedSize(horizontal: false, vertical: true)
            .padding(.top, 10)
    }
}

struct OnboardingIcon: View {
    let systemName: String
    let tint: Color

    @ScaledMetric(relativeTo: .headline) private var width: CGFloat = 26

    var body: some View {
        Image(systemName: systemName)
            .font(.title3)
            .foregroundStyle(tint)
            .frame(width: width)
            .accessibilityHidden(true)
    }
}

/// Title and description, side by side with an icon or a number of minutes.
struct OnboardingOptionText: View {
    let title: String
    var description: String?

    var body: some View {
        VStack(alignment: .leading, spacing: 2) {
            Text(title)
                .font(.headline)
                .foregroundStyle(BryqoTheme.textPrimary)
            if let description {
                Text(description)
                    .font(.subheadline)
                    .foregroundStyle(OnboardingPalette.body)
            }
        }
        .multilineTextAlignment(.leading)
        .fixedSize(horizontal: false, vertical: true)
        .frame(maxWidth: .infinity, alignment: .leading)
    }
}

/// A line where only one can be chosen, with a thin line below it.
struct OnboardingOption<Content: View>: View {
    let isSelected: Bool
    let action: () -> Void
    @ViewBuilder let content: Content

    var body: some View {
        VStack(spacing: 0) {
            Button(action: action) {
                BryqoAdaptiveStack(spacing: BryqoTheme.Spacing.lg) { content }
                    .padding(.vertical, 14)
                    .frame(maxWidth: .infinity, minHeight: 72, alignment: .leading)
                    .contentShape(.rect)
                    .animation(.easeOut(duration: 0.18), value: isSelected)
            }
            .buttonStyle(PressScaleButtonStyle())
            .accessibilityElement(children: .combine)
            .accessibilityAddTraits(isSelected ? [.isButton, .isSelected] : .isButton)
            BryqoDivider()
        }
    }
}

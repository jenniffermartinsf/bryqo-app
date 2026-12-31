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
                    .frame(width: 40, height: 40)
                    .background(BryqoTheme.elevatedSurface, in: .circle)
                    .frame(width: 44, height: 44)
                    .contentShape(.circle)
            }
            .buttonStyle(PressScaleButtonStyle())
            .accessibilityLabel("Voltar")

            BryqoProgressBar(
                progress: Double(step.number) / Double(count),
                height: 8,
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
            .foregroundStyle(PromiseColors.body)
            .fixedSize(horizontal: false, vertical: true)
            .padding(.top, 10)
    }
}

/// The icon of an option or of a line of the plan. One neutral colour: green is the button's.
struct OnboardingIcon: View {
    let systemName: String
    var isSelected = false

    @ScaledMetric(relativeTo: .headline) private var size: CGFloat = 40

    var body: some View {
        Image(systemName: systemName)
            .font(.headline)
            .foregroundStyle(isSelected ? BryqoTheme.river : BryqoTheme.optionIcon)
            .frame(width: size, height: size)
            .background(BryqoTheme.elevatedSurface, in: .rect(cornerRadius: 12))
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
                    .foregroundStyle(PromiseColors.body)
            }
        }
        .multilineTextAlignment(.leading)
        .fixedSize(horizontal: false, vertical: true)
        .frame(maxWidth: .infinity, alignment: .leading)
    }
}

/// A card where only one can be chosen.
struct OnboardingOption<Content: View>: View {
    let isSelected: Bool
    let action: () -> Void
    @ViewBuilder let content: Content

    var body: some View {
        Button(action: action) {
            BryqoAdaptiveStack(spacing: BryqoTheme.Spacing.lg) { content }
                .padding(.horizontal, BryqoTheme.Spacing.lg)
                .padding(.vertical, 14)
                .frame(maxWidth: .infinity, minHeight: 72, alignment: .leading)
                .bryqoOptionBox(isSelected ? .selected : .idle)
        }
        .buttonStyle(PressScaleButtonStyle())
        .accessibilityElement(children: .combine)
        .accessibilityAddTraits(isSelected ? [.isButton, .isSelected] : .isButton)
    }
}

extension View {
    /// The box behind the game, the bars and the plan.
    func onboardingCard(border: Color = BryqoTheme.border) -> some View {
        let shape = RoundedRectangle(cornerRadius: BryqoTheme.Radius.card)
        return padding(BryqoTheme.Spacing.xl)
            .frame(maxWidth: .infinity)
            .background(BryqoTheme.surface, in: shape)
            .overlay { shape.strokeBorder(border) }
    }
}

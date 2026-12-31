import BryqoDomain
import SwiftUI

/// Brix guesses the number the person thought of, in at most seven tries.
struct DemoStep: View {
    let demo: NumberGuess

    @Environment(\.dynamicTypeSize) private var dynamicTypeSize

    var body: some View {
        OnboardingStepBody {
            OnboardingTitle(text: "Pense em um número de 1 a 100.")
            OnboardingDescription(text: "O Brix acerta em até 7 palpites.")

            VStack(spacing: 0) {
                // With large text Brix gives way, so the guess shows without scrolling.
                if !dynamicTypeSize.isAccessibilitySize {
                    BrixAvatar(mood: mood, size: 116)
                }
                Text(status)
                    .font(.footnote.weight(.semibold))
                    .foregroundStyle(BryqoTheme.textSecondary)
                    .padding(.top, 12)
                Text(headline)
                    .bryqoFont(demo.isContradictory ? 24 : 40, relativeTo: .largeTitle, weight: .heavy)
                    .foregroundStyle(BryqoTheme.textPrimary)
                    .contentTransition(.numericText())
                    .dynamicTypeSize(...DynamicTypeSize.accessibility2)
                    .padding(.top, 4)
                Text(detail)
                    .font(.subheadline)
                    .foregroundStyle(PromiseColors.body)
                    .padding(.top, 4)
                RemainingRange(range: demo.range)
                    .padding(.top, 18)
            }
            .multilineTextAlignment(.center)
            .onboardingCard(border: demo.isFound ? BryqoTheme.success : BryqoTheme.border)
            .accessibilityElement(children: .combine)
            .padding(.top, 24)
        }
        // Each new guess is read aloud; the focus stays on the answers.
        .onChange(of: demo) {
            AccessibilityNotification.Announcement("\(headline) \(detail)").post()
        }
    }

    private var mood: BrixMood {
        if demo.isFound { .happy } else if demo.isContradictory { .sad } else { .thinking }
    }

    private var status: String {
        if demo.isFound { "Achei!" } else if demo.isContradictory { "Ops" } else { "Palpite \(demo.attempts + 1)" }
    }

    private var headline: String {
        guard let guess = demo.guess else { return "Essa conta não fechou." }
        return demo.isFound ? "É o \(guess)!" : "É o \(guess)?"
    }

    private var detail: String {
        if demo.isFound {
            return demo.attempts == 1 ? "Precisei de 1 palpite." : "Precisei de \(demo.attempts) palpites."
        }
        guard let count = demo.range?.count else { return "Vamos de novo?" }
        return count == 1 ? "Resta 1 número possível" : "Restam \(count) números possíveis"
    }
}

/// The ruler from 1 to 100: the lit part is where the number can still be.
private struct RemainingRange: View {
    let range: ClosedRange<Int>?

    private static let height: CGFloat = 12

    var body: some View {
        VStack(spacing: 6) {
            GeometryReader { geometry in
                let step = geometry.size.width / CGFloat(NumberGuess.numbers.count)
                // A single number would be a thread: the minimum keeps it visible.
                let width = range.map { max(CGFloat($0.count) * step, Self.height) } ?? 0
                let start = CGFloat((range?.lowerBound ?? 1) - 1) * step
                Capsule()
                    .fill(BryqoTheme.river)
                    .frame(width: width)
                    .offset(x: min(start, geometry.size.width - width))
            }
            .frame(height: Self.height)
            .background(BryqoTheme.track, in: .capsule)
            HStack {
                Text(verbatim: "1")
                Spacer()
                Text(verbatim: "100")
            }
            .font(.footnote.monospacedDigit())
            .foregroundStyle(BryqoTheme.textSecondary)
        }
        .accessibilityHidden(true)
    }
}

/// The three answers or, once they contradict each other, the way to start over.
struct DemoControls: View {
    let demo: NumberGuess
    let onAnswer: (BinarySearchChoice) -> Void
    let onRestart: () -> Void

    var body: some View {
        if demo.isContradictory {
            BryqoPrimaryButton(title: "Recomeçar", action: onRestart)
        } else {
            HStack(spacing: BryqoTheme.Spacing.sm) {
                button("É menor", .lower)
                button("Acertou", .equal, isHighlighted: true)
                button("É maior", .higher)
            }
            // Side by side at every size: "smaller" on the left and "larger" on the right.
            .dynamicTypeSize(...DynamicTypeSize.accessibility2)
        }
    }

    private func button(_ title: String, _ choice: BinarySearchChoice, isHighlighted: Bool = false) -> some View {
        let shape = RoundedRectangle(cornerRadius: BryqoTheme.Radius.input)
        return Button { onAnswer(choice) } label: {
            Text(title)
                .font(.headline.bold())
                .foregroundStyle(isHighlighted ? BryqoTheme.primary : BryqoTheme.textPrimary)
                .lineLimit(1)
                .minimumScaleFactor(0.5)
                .padding(.horizontal, 6)
                .frame(maxWidth: .infinity, minHeight: 54)
                .background(isHighlighted ? BryqoTheme.optionSelected : BryqoTheme.elevatedSurface, in: shape)
                .overlay { shape.strokeBorder(isHighlighted ? BryqoTheme.primary : BryqoTheme.border) }
                .contentShape(shape)
        }
        .buttonStyle(PressScaleButtonStyle())
    }
}

#Preview {
    BryqoScreen { DemoStep(demo: NumberGuess(answers: [.higher])) }
}

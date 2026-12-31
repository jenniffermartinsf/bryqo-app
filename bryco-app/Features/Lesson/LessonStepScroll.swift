import BryqoDomain
import SwiftUI

/// Above the step: its place in the lesson, what kind it is and what the lesson is worth.
struct LessonStepKicker: Equatable {
    let text: String
    /// `nil` when finishing it again gives nothing.
    let xp: Int?

    init(text: String, xp: Int?) {
        self.text = text
        self.xp = xp
    }

    init(number: Int, kind: LessonStepKind, xp: Int?) {
        let name = switch kind {
        case .story: "História"
        case .concept: "Conceito"
        case .singleChoice: "Escolha a resposta"
        case .trueFalse: "Verdadeiro ou falso"
        case .ordering: "Coloque em ordem"
        case .codeCompletion: "Complete o código"
        case .variableTrace: "Pense como a máquina"
        case .binarySearch: "Busca binária"
        case .summary: "Resumo"
        }
        let isReading = [.story, .concept, .summary].contains(kind)
        text = "\(isReading ? "Etapa" : "Questão") \(number), \(name)"
        self.xp = xp
    }
}

/// A step's content, open on the background: it scrolls when it doesn't fit and shakes at each mistake.
struct LessonStepScroll<Content: View>: View {
    let kicker: LessonStepKicker
    let title: String
    let shakeTrigger: Int
    @ViewBuilder let content: Content

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: BryqoTheme.Spacing.lg) {
                BryqoAdaptiveStack(verticalAlignment: .firstTextBaseline, spacing: BryqoTheme.Spacing.sm) {
                    Text(kicker.text)
                        .foregroundStyle(BryqoTheme.textSecondary)
                        .frame(maxWidth: .infinity, alignment: .leading)
                    if let xp = kicker.xp {
                        Text("+\(xp) XP")
                            .fontWeight(.bold)
                            .monospacedDigit()
                            .foregroundStyle(BryqoTheme.sun)
                            .fixedSize()
                    }
                }
                .font(.subheadline)
                BryqoTopicTitle(title: title, size: 26)
                content
            }
            .frame(maxWidth: .infinity, alignment: .leading)
            .padding(.horizontal, BryqoTheme.Spacing.xl)
            .padding(.vertical, BryqoTheme.Spacing.lg)
            .modifier(Shake(trigger: shakeTrigger))
        }
        .scrollBounceBehavior(.basedOnSize)
    }
}

private struct Shake: ViewModifier {
    let trigger: Int

    func body(content: Self.Content) -> some View {
        content.keyframeAnimator(initialValue: CGFloat(0), trigger: trigger) { view, offset in
            view.offset(x: offset)
        } keyframes: { _ in
            LinearKeyframe(8, duration: 0.07)
            LinearKeyframe(-8, duration: 0.07)
            LinearKeyframe(6, duration: 0.07)
            LinearKeyframe(-6, duration: 0.07)
            LinearKeyframe(3, duration: 0.07)
            LinearKeyframe(0, duration: 0.07)
        }
    }
}

/// A question inside a step that already has a title.
struct LessonPrompt: View {
    let text: String

    var body: some View {
        Text(text)
            .font(.title3.bold())
            .foregroundStyle(BryqoTheme.textPrimary)
            .fixedSize(horizontal: false, vertical: true)
    }
}

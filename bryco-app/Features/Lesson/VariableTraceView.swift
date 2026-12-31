import BryqoDomain
import SwiftUI

/// "Pense como a máquina" — the learner steps through pseudocode predicting the running state.
/// Self-contained: owns its scroll + bottom button and reports the outcome to the lesson.
struct VariableTraceView: View {
    let kicker: LessonStepKicker
    let title: String
    let exercise: VariableTraceExercise
    let onFinished: (_ mistakes: Int, _ correct: Int) -> Void

    @State private var vm: VariableTraceViewModel

    init(kicker: LessonStepKicker, title: String, exercise: VariableTraceExercise, onFinished: @escaping (Int, Int) -> Void) {
        self.kicker = kicker
        self.title = title
        self.exercise = exercise
        self.onFinished = onFinished
        _vm = State(wrappedValue: VariableTraceViewModel(exercise: exercise))
    }

    var body: some View {
        VStack(spacing: 0) {
            LessonStepScroll(kicker: kicker, title: title, shakeTrigger: vm.shakeTrigger) {
                Text(exercise.intro.withoutBackticks)
                    .font(.body)
                    .foregroundStyle(BryqoTheme.textSecondary)
                code
                if !vm.revealed.isEmpty { machineState }
                BryqoDivider()
                question
            }
            bottomBar
        }
        .animation(.spring(response: 0.35, dampingFraction: 0.85), value: vm.hasAnswered)
        .sensoryFeedback(.error, trigger: vm.shakeTrigger)
        .sensoryFeedback(.success, trigger: vm.correctCount)
    }

    private var code: some View {
        ScrollView(.horizontal) {
            VStack(alignment: .leading, spacing: 0) {
                ForEach(Array(exercise.codeLines.enumerated()), id: \.offset) { index, line in
                    let isActive = index == vm.currentStep.highlightedLine
                    Text(line)
                        .font(.subheadline.monospaced())
                        .foregroundStyle(isActive ? BryqoTheme.textPrimary : BryqoTheme.textSecondary)
                        .padding(.horizontal, 14)
                        .padding(.vertical, 5)
                        .frame(maxWidth: .infinity, alignment: .leading)
                        .background(isActive ? BryqoTheme.river.opacity(0.22) : .clear)
                        .accessibilityValue(isActive ? "linha atual" : "")
                }
            }
            .padding(.vertical, 10)
            .containerRelativeFrame(.horizontal, alignment: .leading) { width, _ in width }
            .fixedSize(horizontal: false, vertical: true)
        }
        .scrollIndicators(.hidden)
        .background(CodeSnippetView.background, in: .rect(cornerRadius: 14))
        .clipShape(.rect(cornerRadius: 14))
        .overlay { RoundedRectangle(cornerRadius: 14).strokeBorder(BryqoTheme.border) }
    }

    private var machineState: some View {
        VStack(alignment: .leading, spacing: BryqoTheme.Spacing.sm) {
            Text("Estado da máquina")
                .font(.footnote.weight(.semibold))
                .foregroundStyle(BryqoTheme.textSecondary)
            ScrollView(.horizontal) {
                HStack(spacing: BryqoTheme.Spacing.sm) {
                    ForEach(vm.revealed) { item in
                        Text("\(item.variable.withoutBackticks) = \(item.value.withoutBackticks)")
                            .font(.subheadline.monospaced().weight(.semibold))
                            .foregroundStyle(BryqoTheme.textPrimary)
                            .padding(.horizontal, BryqoTheme.Spacing.md)
                            .padding(.vertical, 6)
                            .background(BryqoTheme.elevatedSurface, in: .rect(cornerRadius: 10))
                    }
                }
            }
            .scrollIndicators(.hidden)
        }
    }

    private var question: some View {
        VStack(alignment: .leading, spacing: BryqoTheme.Spacing.lg) {
            LessonPrompt(text: vm.currentStep.prompt.withoutBackticks)
            VStack(spacing: 10) {
                ForEach(vm.currentStep.options, id: \.self) { option in
                    BryqoOption(
                        text: option.withoutBackticks,
                        state: BryqoOptionState(
                            isSelected: vm.selectedAnswer == option, isCorrect: option == vm.currentStep.correctAnswer,
                            hasAnswered: vm.hasAnswered
                        ),
                        isCode: true
                    ) { vm.select(option) }
                }
            }
            .disabled(vm.hasAnswered)
            Text("Linha \(vm.stepIndex + 1) de \(exercise.steps.count)")
                .font(.footnote.weight(.semibold))
                .foregroundStyle(BryqoTheme.textSecondary)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
    }

    @ViewBuilder
    private var bottomBar: some View {
        if vm.hasAnswered {
            AnswerFeedback(
                isCorrect: vm.isAnswerCorrect,
                explanation: vm.currentStep.explanation.withoutBackticks,
                buttonTitle: "Continuar"
            ) {
                if vm.isLastStep { onFinished(vm.mistakeCount, vm.correctCount) } else { vm.advance() }
            }
            .transition(.move(edge: .bottom).combined(with: .opacity))
        } else {
            BryqoPrimaryButton(
                title: "Verificar",
                state: vm.canVerify ? .normal : .disabled(missing: "Escolha uma opção para continuar")
            ) { vm.verify() }
            .padding(BryqoTheme.Spacing.xl)
        }
    }
}

private extension String {
    /// The content marks code with backticks; the monospaced text already says it.
    var withoutBackticks: String { replacing("`", with: "") }
}

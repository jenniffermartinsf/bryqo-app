import BryqoDomain
import SwiftUI

/// Interactive binary-search playground: the learner drives the search by comparing the target to
/// the middle element and watches half of the array get discarded each step. Self-contained; owns
/// its scroll + bottom button and reports the mistake count back to the lesson on completion.
struct BinarySearchPlaygroundView: View {
    let kicker: LessonStepKicker
    let title: String
    let exercise: BinarySearchExercise
    let onFinished: (_ mistakes: Int) -> Void

    @State private var vm: BinarySearchViewModel
    @ScaledMetric(relativeTo: .headline) private var cellWidth = 48.0

    init(kicker: LessonStepKicker, title: String, exercise: BinarySearchExercise, onFinished: @escaping (Int) -> Void) {
        self.kicker = kicker
        self.title = title
        self.exercise = exercise
        self.onFinished = onFinished
        _vm = State(wrappedValue: BinarySearchViewModel(exercise: exercise))
    }

    var body: some View {
        VStack(spacing: 0) {
            LessonStepScroll(kicker: kicker, title: title, shakeTrigger: vm.shakeTrigger) {
                Text(exercise.intro)
                    .font(.body)
                    .foregroundStyle(BryqoTheme.textSecondary)
                VStack(alignment: .leading, spacing: BryqoTheme.Spacing.lg) {
                    Text("Alvo: \(exercise.target)")
                        .font(.title2.bold().monospacedDigit())
                        .foregroundStyle(BryqoTheme.textPrimary)
                    numbers
                    if vm.isFinished { result } else { question }
                }
                .frame(maxWidth: .infinity, alignment: .leading)
            }
            if vm.isFinished {
                BryqoPrimaryButton(title: "Continuar") { onFinished(vm.mistakeCount) }
                    .padding(BryqoTheme.Spacing.xl)
            }
        }
        .sensoryFeedback(.error, trigger: vm.shakeTrigger)
        .sensoryFeedback(.success, trigger: vm.isFinished)
        .animation(.spring(response: 0.35, dampingFraction: 0.85), value: vm.state)
    }

    // MARK: - Numbers

    /// The whole list stays in sight, in as many rows as it needs: seeing half of it go is the lesson.
    private var numbers: some View {
        LazyVGrid(columns: [GridItem(.adaptive(minimum: cellWidth), spacing: 6)], spacing: 6) {
            ForEach(Array(exercise.array.enumerated()), id: \.offset) { index, value in
                cell(index: index, value: value)
            }
        }
        .accessibilityElement(children: .ignore)
        .accessibilityLabel("Números ainda na busca: \(remaining)")
    }

    private var remaining: String {
        exercise.array.enumerated().filter { !vm.discarded.contains($0.offset) }.map { "\($0.element)" }
            .joined(separator: ", ")
    }

    private func cell(index: Int, value: Int) -> some View {
        let isMiddle = index == vm.state.mid
        let isFound = vm.found && isMiddle
        let shape = RoundedRectangle(cornerRadius: 12)
        return Text("\(value)")
            .font(.headline.monospacedDigit())
            .foregroundStyle(isMiddle ? BryqoTheme.background : BryqoTheme.textPrimary)
            .frame(maxWidth: .infinity, minHeight: 44)
            .background(isFound ? BryqoTheme.success : isMiddle ? BryqoTheme.sun : BryqoTheme.option, in: shape)
            .overlay { shape.strokeBorder(isMiddle ? .clear : BryqoTheme.optionBorder) }
            .opacity(vm.discarded.contains(index) ? 0.3 : 1)
    }

    // MARK: - Question

    @ViewBuilder
    private var question: some View {
        if let middle = vm.state.midValue {
            LessonPrompt(text: "O alvo \(exercise.target) é menor, igual ou maior que \(middle), o valor do meio?")
            BryqoAdaptiveStack(spacing: 10) {
                choice("Menor", .lower)
                choice("Igual", .equal)
                choice("Maior", .higher)
            }
            if vm.lastWasWrong {
                Text("Ainda não. Compare \(exercise.target) com \(middle) de novo.")
                    .font(.subheadline)
                    .foregroundStyle(BryqoTheme.coral)
            }
        }
    }

    private func choice(_ title: String, _ choice: BinarySearchChoice) -> some View {
        Button { vm.choose(choice) } label: {
            Text(title)
                .font(.headline)
                .foregroundStyle(BryqoTheme.textPrimary)
                .frame(maxWidth: .infinity, minHeight: 52)
                .bryqoOptionBox(.idle)
        }
        .buttonStyle(PressScaleButtonStyle())
    }

    private var result: some View {
        Text(resultText)
            .font(.body.weight(.semibold))
            .foregroundStyle(BryqoTheme.textPrimary)
            .fixedSize(horizontal: false, vertical: true)
    }

    private var resultText: String {
        guard vm.found else { return "O alvo não está na lista." }
        let steps = "\(vm.stepsTaken) \(vm.stepsTaken == 1 ? "passo" : "passos")"
        return "Achou em \(steps)! Uma busca linear poderia levar até \(vm.linearWorstCase)."
    }
}

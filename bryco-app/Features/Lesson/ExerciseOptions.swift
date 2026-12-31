import BryqoDomain
import SwiftUI

/// The options of a single choice, ordering, code completion and true or false.
struct ExerciseOptions: View {
    let step: LessonStep
    let exercise: Exercise
    let viewModel: LessonViewModel

    var body: some View {
        VStack(alignment: .leading, spacing: BryqoTheme.Spacing.lg) {
            // The prompt is the title of every other kind.
            if isOrdering {
                Text(step.body.isEmpty ? exercise.prompt : step.body)
                    .font(.body)
                    .foregroundStyle(BryqoTheme.textSecondary)
            }
            if let snippet {
                CodeSnippetView(snippet: snippet)
            }
            if step.kind == .trueFalse {
                BryqoAdaptiveStack(horizontalAlignment: .center, spacing: BryqoTheme.Spacing.md) {
                    ForEach(viewModel.options) { TrueFalseOption(option: $0, state: state(of: $0)) { select($0) } }
                }
                .fixedSize(horizontal: false, vertical: true)
            } else {
                VStack(spacing: 10) {
                    ForEach(viewModel.options) { option in
                        BryqoOption(
                            text: option.text, state: state(of: option), order: order(of: option),
                            isCode: step.kind == .codeCompletion
                        ) { select(option) }
                    }
                }
            }
        }
        .disabled(viewModel.hasAnswered)
        .frame(maxWidth: .infinity, alignment: .leading)
    }

    private var isOrdering: Bool { step.kind == .ordering }

    /// In a completion, the gap shows the choice.
    private var snippet: CodeSnippet? {
        guard let snippet = exercise.codeSnippet else { return nil }
        guard step.kind == .codeCompletion, let id = viewModel.selectedOptionIds.first,
              let choice = exercise.options.first(where: { $0.id == id }) else { return snippet }
        return CodeSnippet(code: snippet.code.replacing("___", with: choice.text), language: snippet.language)
    }

    /// An ordering is judged place by place: each option of the sequence is right where it was put or not.
    private func state(of option: ExerciseOption) -> BryqoOptionState {
        let place = viewModel.selectedOptionIds.firstIndex(of: option.id)
        guard isOrdering else {
            return BryqoOptionState(
                isSelected: place != nil, isCorrect: exercise.correctOptionIds.contains(option.id),
                hasAnswered: viewModel.hasAnswered
            )
        }
        guard let place else { return .idle }
        let isRight = exercise.correctOptionIds.indices.contains(place) && exercise.correctOptionIds[place] == option.id
        return BryqoOptionState(isSelected: true, isCorrect: isRight, hasAnswered: viewModel.hasAnswered)
    }

    private func order(of option: ExerciseOption) -> Int? {
        guard isOrdering else { return nil }
        return viewModel.selectedOptionIds.firstIndex(of: option.id).map { $0 + 1 }
    }

    private func select(_ option: ExerciseOption) {
        viewModel.selectOption(option)
    }
}

private struct TrueFalseOption: View {
    let option: ExerciseOption
    let state: BryqoOptionState
    let onSelect: (ExerciseOption) -> Void

    var body: some View {
        Button { onSelect(option) } label: {
            VStack(spacing: BryqoTheme.Spacing.sm) {
                Image(systemName: option.id == "true" ? "checkmark.circle.fill" : "xmark.circle")
                    .font(.title2)
                    .foregroundStyle(state.tint)
                Text(option.text)
                    .font(.headline)
                    .foregroundStyle(BryqoTheme.textPrimary)
                    .multilineTextAlignment(.center)
            }
            .padding(BryqoTheme.Spacing.md)
            .frame(maxWidth: .infinity, minHeight: 84, maxHeight: .infinity)
            .bryqoOptionBox(state)
        }
        .buttonStyle(PressScaleButtonStyle())
        .accessibilityAddTraits(state == .selected ? .isSelected : [])
        .accessibilityLabel(option.text)
        .accessibilityValue(state.accessibilityValue)
    }
}

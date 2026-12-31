import BryqoDomain
import SwiftUI

enum LessonMode {
    case learn    // first-time completion — awards full XP, advances the trail
    case review   // spaced-repetition session on an already-completed lesson
}

struct LessonView: View {
    let appState: BryqoAppState
    let lesson: Lesson
    let mode: LessonMode

    @Environment(\.dismiss) private var dismiss
    @State private var viewModel: LessonViewModel
    @State private var asksToLeave = false
    /// XP earned, once the lesson is over and saved.
    @State private var earnedXp: Int?

    init(appState: BryqoAppState, lesson: Lesson, mode: LessonMode = .learn) {
        self.appState = appState
        self.lesson = lesson
        self.mode = mode
        _viewModel = State(wrappedValue: LessonViewModel(
            lesson: lesson,
            initialHearts: appState.progress.hearts,
            loseHearts: { appState.loseHearts($0) }
        ))
    }

    var body: some View {
        BryqoScreen {
            if let earnedXp {
                LessonCompletionView(
                    xpEarned: earnedXp,
                    correctCount: viewModel.correctCount,
                    questionCount: lesson.questionCount
                ) { dismiss() }
                .transition(.opacity)
            } else {
                VStack(spacing: 0) {
                    topBar
                    step
                }
            }
        }
        .animation(.easeOut(duration: 0.3), value: earnedXp)
        .overlay {
            if viewModel.isOutOfHearts {
                NoHeartsOverlay(appState: appState) { dismiss() }
                    .transition(.opacity)
            }
        }
        .animation(.easeOut(duration: 0.3), value: viewModel.isOutOfHearts)
        .toolbar(.hidden, for: .navigationBar)
        .navigationBarBackButtonHidden()
        // A swipe would leave without asking.
        .swipeBackLocked(viewModel.hasSomethingToLose && earnedXp == nil)
        .sensoryFeedback(.success, trigger: viewModel.correctCount)
        .sensoryFeedback(.error, trigger: viewModel.shakeTrigger)
        .onAppear { BryqoAnalytics.lessonStarted(lessonId: lesson.id) }
        // Saved as it ends, not on the way out: closing the app on the last screen keeps the lesson.
        .onChange(of: viewModel.isComplete) { finish() }
        // A heart that comes back during the lesson counts in it.
        .onChange(of: appState.progress.hearts) { viewModel.updateHearts($1) }
        .alert("Sair da lição?", isPresented: $asksToLeave) {
            Button("Sair", role: .destructive) { dismiss() }
            Button("Continuar a lição", role: .cancel) {}
        } message: {
            Text("O que você fez nesta lição não fica salvo. Os corações perdidos não voltam.")
        }
    }

    private func finish() {
        guard viewModel.isComplete, earnedXp == nil else { return }
        earnedXp = switch mode {
        case .learn: appState.completeLesson(lesson, mistakeCount: viewModel.mistakeCount)
        case .review: appState.completeReview(lesson, mistakeCount: viewModel.mistakeCount)
        }
    }

    // MARK: - Top bar

    private var topBar: some View {
        HStack(spacing: BryqoTheme.Spacing.md) {
            Button {
                if viewModel.hasSomethingToLose { asksToLeave = true } else { dismiss() }
            } label: {
                Image(systemName: "xmark")
                    .font(.subheadline.bold())
                    .foregroundStyle(BryqoTheme.textPrimary)
                    .frame(width: 40, height: 40)
                    .background(BryqoTheme.elevatedSurface, in: .circle)
                    .frame(width: 44, height: 44)
                    .contentShape(.rect)
            }
            .buttonStyle(.plain)
            // The button doesn't grow with the text, so its icon doesn't either.
            .dynamicTypeSize(...DynamicTypeSize.xLarge)
            .accessibilityLabel("Sair da lição")

            BryqoProgressBar(progress: viewModel.progress, height: 10, accessibilityLabel: "Progresso da lição")

            HeartsView(hearts: viewModel.hearts)
        }
        .padding(.horizontal, BryqoTheme.Spacing.xl)
        .padding(.vertical, BryqoTheme.Spacing.sm)
    }

    // MARK: - Step

    @ViewBuilder
    private var step: some View {
        let step = viewModel.currentStep
        // The interactive steps own their scroll and button, and report the outcome when they end.
        if let trace = step.variableTrace {
            VariableTraceView(title: step.title, exercise: trace) { mistakes, correct in
                viewModel.applyTraceResult(mistakes: mistakes, correct: correct)
            }
            .id(step.id)
        } else if let search = step.binarySearch {
            BinarySearchPlaygroundView(title: step.title, exercise: search) { mistakes in
                viewModel.applyTraceResult(mistakes: mistakes, correct: 1)
            }
            .id(step.id)
        } else {
            LessonStepScroll(title: step.title, shakeTrigger: viewModel.shakeTrigger) {
                if let exercise = step.exercise {
                    ExerciseCard(step: step, exercise: exercise, viewModel: viewModel)
                } else if !step.body.isEmpty {
                    Text(step.body)
                        .font(.body)
                        .lineSpacing(5)
                        .foregroundStyle(BryqoTheme.textPrimary)
                        .frame(maxWidth: .infinity, alignment: .leading)
                        .bryqoCard(padding: BryqoTheme.Spacing.xl)
                }
            }
            .id(step.id)
            bottomBar(for: step)
        }
    }

    @ViewBuilder
    private func bottomBar(for step: LessonStep) -> some View {
        Group {
            if let exercise = step.exercise, viewModel.hasAnswered {
                AnswerFeedback(
                    isCorrect: viewModel.isAnswerCorrect,
                    explanation: explanation(of: exercise, in: step),
                    buttonTitle: continueTitle
                ) { viewModel.advance() }
                .transition(.move(edge: .bottom).combined(with: .opacity))
            } else if step.exercise != nil {
                BryqoPrimaryButton(
                    title: "VERIFICAR",
                    state: viewModel.canVerify ? .normal : .disabled(missing: viewModel.missingAnswer)
                ) { viewModel.verify() }
                .padding(BryqoTheme.Spacing.xl)
            } else {
                BryqoPrimaryButton(title: continueTitle) { viewModel.advance() }
                    .padding(BryqoTheme.Spacing.xl)
            }
        }
        .animation(.spring(response: 0.35, dampingFraction: 0.85), value: viewModel.hasAnswered)
    }

    private var continueTitle: String { viewModel.isLastStep ? "CONCLUIR LIÇÃO" : "CONTINUAR" }

    /// A wrong ordering says the right one first.
    private func explanation(of exercise: Exercise, in step: LessonStep) -> String {
        guard step.kind == .ordering, !viewModel.isAnswerCorrect else { return exercise.explanation }
        let order = exercise.correctOptionIds.enumerated().compactMap { index, id in
            exercise.options.first { $0.id == id }.map { "\(index + 1). \($0.text)" }
        }
        return "A ordem certa:\n\(order.joined(separator: "\n"))\n\n\(exercise.explanation)"
    }
}

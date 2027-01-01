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
    let onShowValley: () -> Void

    @Environment(\.dismiss) private var dismiss
    @Environment(\.dynamicTypeSize) private var dynamicTypeSize
    @State private var viewModel: LessonViewModel
    @State private var asksToLeave = false
    /// Once the lesson is over and saved.
    @State private var outcome: LessonOutcome?
    /// What finishing it is worth, read at the start: afterwards it counts as done.
    @State private var xpToEarn: Int?
    @State private var isOfferingReminder = false

    init(
        appState: BryqoAppState, lesson: Lesson, mode: LessonMode = .learn, onShowValley: @escaping () -> Void
    ) {
        self.appState = appState
        self.lesson = lesson
        self.mode = mode
        self.onShowValley = onShowValley
        let xp: Int? = switch mode {
        case .learn: appState.isLessonCompleted(lesson) ? nil : lesson.xpReward
        case .review: GamificationRules.reviewXp
        }
        _xpToEarn = State(wrappedValue: xp)
        _viewModel = State(wrappedValue: LessonViewModel(
            lesson: lesson,
            initialHearts: appState.progress.hearts,
            loseHearts: { appState.loseHearts($0) }
        ))
    }

    var body: some View {
        ZStack {
            BryqoTheme.background.ignoresSafeArea()
            if let outcome {
                LessonCompletionView(outcome: outcome, onContinue: leaveFinished, onShowValley: onShowValley)
                    .transition(.opacity)
            } else {
                GeometryReader { proxy in
                    VStack(spacing: 0) {
                        topBar(in: proxy.size).bryqoReadableWidth()
                        trail(in: proxy.size)
                        VStack(spacing: 0) { step }.bryqoReadableWidth()
                    }
                }
            }
        }
        .animation(.easeOut(duration: 0.3), value: outcome == nil)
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
        .swipeBackLocked(viewModel.hasSomethingToLose && outcome == nil)
        .sensoryFeedback(.success, trigger: viewModel.correctCount)
        .sensoryFeedback(.error, trigger: viewModel.shakeTrigger)
        .onAppear { BryqoAnalytics.lessonStarted(lessonId: lesson.id) }
        // Saved as it ends, not on the way out: closing the app on the last screen keeps the lesson.
        .onChange(of: viewModel.isComplete) { finish() }
        // A heart that comes back during the lesson counts in it.
        .onChange(of: appState.progress.hearts) { viewModel.updateHearts($1) }
        // Any answer, a swipe down included, goes on to where "Continuar" was going.
        .sheet(isPresented: $isOfferingReminder, onDismiss: { dismiss() }) {
            ReminderOfferSheet(streakDays: appState.progress.streakDays) { appState.setNotificationsEnabled(true) }
        }
        .alert("Sair da lição?", isPresented: $asksToLeave) {
            Button("Sair", role: .destructive) { dismiss() }
            Button("Continuar a lição", role: .cancel) {}
        } message: {
            Text("O que você fez nesta lição não fica salvo. Os corações perdidos não voltam.")
        }
    }

    private func leaveFinished() {
        guard appState.shouldOfferReminder else { return dismiss() }
        appState.reminderWasOffered()
        isOfferingReminder = true
    }

    private func finish() {
        guard viewModel.isComplete, outcome == nil else { return }
        let before = work
        let xp = switch mode {
        case .learn: appState.completeLesson(lesson, mistakeCount: viewModel.mistakeCount)
        case .review: appState.completeReview(lesson, mistakeCount: viewModel.mistakeCount)
        }
        outcome = LessonOutcome(
            lesson: lesson, mode: mode, xp: xp, correctCount: viewModel.correctCount,
            streakDays: appState.progress.streakDays, before: before, after: work
        )
    }

    /// The work this lesson is a piece of.
    private var work: ValleyProject? {
        ValleyProject.containing(
            lessonId: lesson.id, units: appState.content.units, completed: appState.progress.completedLessonIds
        )
    }

    // MARK: - Top bar

    private func topBar(in screen: CGSize) -> some View {
        HStack(spacing: BryqoTheme.Spacing.sm) {
            BryqoCloseButton(label: "Sair da lição") {
                if viewModel.hasSomethingToLose { asksToLeave = true } else { dismiss() }
            }

            Group {
                // Beside text this large the name would break letter by letter: the bar takes its place.
                // It also stands for the river where there is no height for it.
                if dynamicTypeSize.isAccessibilitySize || screen.isShort {
                    BryqoProgressBar(progress: viewModel.progress, height: 10, accessibilityLabel: "Progresso da lição")
                } else {
                    Text(lesson.title)
                        .font(.headline)
                        .foregroundStyle(BryqoTheme.textPrimary)
                        .multilineTextAlignment(.center)
                        .fixedSize(horizontal: false, vertical: true)
                        .accessibilityAddTraits(.isHeader)
                }
            }
            .frame(maxWidth: .infinity)

            HeartsView(hearts: viewModel.hearts)
                .frame(minWidth: 44, alignment: .trailing)
        }
        .padding(.horizontal, BryqoTheme.Spacing.xl)
        .padding(.vertical, BryqoTheme.Spacing.xs)
    }

    // MARK: - Trail

    /// The steps along the river. Text at the accessibility sizes, or on a low screen, needs the room.
    @ViewBuilder
    private func trail(in screen: CGSize) -> some View {
        if !dynamicTypeSize.isAccessibilitySize, !screen.isShort {
            RiverScene(
                statuses: viewModel.stepStatuses, selectedIndex: viewModel.stepIndex, mood: mood,
                cheers: viewModel.correctCount
            ) { _, disc in disc }
                .frame(height: min(max(screen.height * 0.23, 152), 200))
                .accessibilityElement(children: .ignore)
                .accessibilityLabel("Progresso da lição")
                .accessibilityValue("Etapa \(viewModel.stepIndex + 1) de \(lesson.steps.count)")
        }
    }

    /// He thinks along with the question and reacts to the answer.
    private var mood: BrixMood {
        guard viewModel.hasAnswered else { return viewModel.currentStep.isQuestion ? .thinking : .neutral }
        return viewModel.isAnswerCorrect ? .happy : .sad
    }

    // MARK: - Step

    @ViewBuilder
    private var step: some View {
        let step = viewModel.currentStep
        let kicker = LessonStepKicker(number: viewModel.stepIndex + 1, kind: step.kind, xp: xpToEarn)
        // The interactive steps own their scroll and button, and report the outcome when they end.
        if let trace = step.variableTrace {
            VariableTraceView(kicker: kicker, title: step.title, exercise: trace) { mistakes, correct in
                viewModel.applyTraceResult(mistakes: mistakes, correct: correct)
            }
            .id(step.id)
        } else if let search = step.binarySearch {
            BinarySearchPlaygroundView(kicker: kicker, title: step.title, exercise: search) { mistakes in
                viewModel.applyTraceResult(mistakes: mistakes, correct: 1)
            }
            .id(step.id)
        } else {
            LessonStepScroll(kicker: kicker, title: title(of: step), shakeTrigger: viewModel.shakeTrigger) {
                if let exercise = step.exercise {
                    ExerciseOptions(step: step, exercise: exercise, viewModel: viewModel)
                } else if !step.body.isEmpty {
                    Text(step.body)
                        .font(.title3)
                        .lineSpacing(5)
                        .foregroundStyle(BryqoTheme.textPrimary)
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
                    title: "Verificar",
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

    /// A question is its own title. In an ordering, the title says what the sequence is about.
    private func title(of step: LessonStep) -> String {
        guard step.kind != .ordering, let exercise = step.exercise else { return step.title }
        return exercise.prompt
    }

    private var continueTitle: String { viewModel.isLastStep ? "Concluir lição" : "Continuar" }

    /// A wrong ordering says the right one first.
    private func explanation(of exercise: Exercise, in step: LessonStep) -> String {
        guard step.kind == .ordering, !viewModel.isAnswerCorrect else { return exercise.explanation }
        let order = exercise.correctOptionIds.enumerated().compactMap { index, id in
            exercise.options.first { $0.id == id }.map { "\(index + 1). \($0.text)" }
        }
        return "A ordem certa:\n\(order.joined(separator: "\n"))\n\n\(exercise.explanation)"
    }
}

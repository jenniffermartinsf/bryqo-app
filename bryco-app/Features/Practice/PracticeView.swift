import BryqoDomain
import SwiftUI

/// Questions on the river, one stop each, and the training's code challenge at the end. Leaving asks
/// nothing: every answer is already saved.
struct PracticeView: View {
    let appState: BryqoAppState
    let router: AppRouter

    @Environment(\.dismiss) private var dismiss
    @Environment(\.dynamicTypeSize) private var dynamicTypeSize
    @State private var model: PracticeModel

    init(appState: BryqoAppState, kind: PracticeModel.Kind, router: AppRouter) {
        self.appState = appState
        self.router = router
        _model = State(wrappedValue: PracticeModel(appState: appState, kind: kind))
    }

    var body: some View {
        ZStack {
            BryqoTheme.background.ignoresSafeArea()
            content
        }
        .toolbar(.hidden, for: .navigationBar)
        .navigationBarBackButtonHidden()
        .task {
            // Coming back to this screen doesn't start over.
            if model.phase == .loading { await model.start() }
        }
    }

    @ViewBuilder
    private var content: some View {
        switch model.phase {
        case .loading:
            ProgressView()
        case .noQuestions:
            if case .review(let lesson) = model.kind {
                LessonView(appState: appState, lesson: lesson, mode: .review, onShowValley: router.showValley)
            } else {
                PracticeUnavailable(
                    title: "Nada para treinar ainda",
                    message: "Conclua uma lição na trilha e o treino começa por ela."
                ) { dismiss() }
            }
        case .asking:
            GeometryReader { proxy in
                VStack(spacing: 0) {
                    topBar(in: proxy.size).bryqoReadableWidth()
                    river(in: proxy.size)
                    VStack(spacing: 0) {
                        PracticeQuestionView(model: model)
                        bottomBar
                    }
                    .bryqoReadableWidth()
                }
            }
            .sensoryFeedback(trigger: model.session.hasAnswered) { _, hasAnswered in
                hasAnswered ? (model.session.isCorrect ? .success : .error) : nil
            }
        case .challenge(let id):
            ChallengeView(
                appState: appState, challengeId: id, onClose: { dismiss() },
                onSkip: { model.finishChallenge(isSolved: false, xp: 0) },
                onFinish: { model.finishChallenge(isSolved: $0 == .solved, xp: $1) }
            )
        case .done(let outcome):
            PracticeCompletionView(
                outcome: outcome, onClose: { dismiss() },
                onTrainMore: { Task { await model.start() } },
                onReadLesson: { router.replaceTop(with: .lesson($0)) }
            )
        }
    }

    private func topBar(in screen: CGSize) -> some View {
        HStack(spacing: BryqoTheme.Spacing.sm) {
            BryqoCloseButton(label: model.kind == .training ? "Sair do treino" : "Sair da revisão") { dismiss() }
            Group {
                if dynamicTypeSize.isAccessibilitySize || screen.isShort {
                    BryqoProgressBar(
                        progress: Double(model.session.index) / Double(model.stepCount), height: 10,
                        accessibilityLabel: "Progresso"
                    )
                } else {
                    Text(model.kind == .training ? "Treino do dia" : "Revisão")
                        .font(.headline)
                        .foregroundStyle(BryqoTheme.textPrimary)
                        .accessibilityAddTraits(.isHeader)
                }
            }
            .frame(maxWidth: .infinity)
            Text(verbatim: "\(model.session.index + 1)/\(model.stepCount)")
                .font(.subheadline.monospacedDigit())
                .foregroundStyle(BryqoTheme.textSecondary)
                .frame(minWidth: 44, alignment: .trailing)
                .fixedSize()
                .accessibilityLabel("Etapa \(model.session.index + 1) de \(model.stepCount)")
        }
        .padding(.horizontal, BryqoTheme.Spacing.xl)
        .padding(.vertical, BryqoTheme.Spacing.xs)
    }

    /// Text at the accessibility sizes, or on a low screen, needs the room.
    @ViewBuilder
    private func river(in screen: CGSize) -> some View {
        if !dynamicTypeSize.isAccessibilitySize, !screen.isShort {
            RiverScene(
                statuses: model.stepStatuses, selectedIndex: model.session.index, mood: mood,
                cheers: model.session.correctCount
            ) { _, disc in disc }
                .frame(height: min(max(screen.height * 0.23, 152), 200))
                .accessibilityHidden(true)
        }
    }

    private var mood: BrixMood {
        guard model.session.hasAnswered else { return .thinking }
        return model.session.isCorrect ? .happy : .sad
    }

    private var bottomBar: some View {
        Group {
            if model.session.hasAnswered {
                AnswerFeedback(
                    isCorrect: model.session.isCorrect, explanation: model.session.question.exercise.explanation,
                    buttonTitle: model.isLastStep ? "Concluir" : "Continuar"
                ) { model.advance() }
                    .transition(.move(edge: .bottom).combined(with: .opacity))
            } else {
                BryqoPrimaryButton(
                    title: "Verificar",
                    state: model.session.selectedOptionId == nil
                        ? .disabled(missing: "Escolha uma opção para continuar") : .normal
                ) { model.verify() }
                    .padding(BryqoTheme.Spacing.xl)
            }
        }
        .animation(.spring(response: 0.35, dampingFraction: 0.85), value: model.session.hasAnswered)
    }
}

private struct PracticeQuestionView: View {
    let model: PracticeModel

    private var question: PracticeQuestion { model.session.question }

    var body: some View {
        LessonStepScroll(
            kicker: LessonStepKicker(
                text: "\(model.lessonTitle(of: question)), \(question.level.name)", xp: model.xpPerAnswer
            ),
            title: question.exercise.prompt, shakeTrigger: model.session.mistakeCount
        ) {
            if let snippet = question.exercise.codeSnippet { CodeSnippetView(snippet: snippet) }
            Group {
                if question.kind == .trueFalse {
                    BryqoAdaptiveStack(horizontalAlignment: .center, spacing: BryqoTheme.Spacing.md) {
                        ForEach(question.exercise.options) { option in
                            TrueFalseOption(option: option, state: model.session.state(of: option)) { model.select($0) }
                        }
                    }
                    .fixedSize(horizontal: false, vertical: true)
                } else {
                    VStack(spacing: 10) {
                        ForEach(question.exercise.options) { option in
                            BryqoOption(text: option.text, state: model.session.state(of: option)) { model.select(option) }
                        }
                    }
                }
            }
            .disabled(model.session.hasAnswered)
        }
        .id(model.session.index)
    }
}

/// Nothing to do on this screen, and why.
struct PracticeUnavailable: View {
    let title: String
    let message: String
    let onClose: () -> Void

    var body: some View {
        VStack(spacing: BryqoTheme.Spacing.lg) {
            ScrollView {
                VStack(spacing: BryqoTheme.Spacing.md) {
                    BrixAvatar(size: 120)
                    BryqoTopicTitle(title: title)
                    Text(message)
                        .font(.body)
                        .foregroundStyle(BryqoTheme.textSecondary)
                }
                .multilineTextAlignment(.center)
                .frame(maxWidth: .infinity)
            }
            .defaultScrollAnchor(.center, for: .alignment)
            BryqoPrimaryButton(title: "Voltar", action: onClose)
        }
        .padding(BryqoTheme.Spacing.xl)
        .bryqoReadableWidth()
    }
}

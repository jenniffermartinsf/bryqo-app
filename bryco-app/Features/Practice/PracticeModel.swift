import BryqoDomain
import Observation

/// The daily training or the review of one concept.
@Observable
final class PracticeModel {
    enum Kind: Equatable {
        case training
        case review(Lesson)
    }

    enum Phase: Equatable {
        case loading
        /// Nothing to ask yet: a review goes through the lesson itself.
        case noQuestions
        case asking
        /// The training's last step, with the questions already answered.
        case challenge(String)
        case done(PracticeOutcome)
    }

    let kind: Kind
    private(set) var phase = Phase.loading
    private(set) var session = PracticeSession(questions: [])
    /// The challenge that comes after the training's questions, if any.
    private(set) var challengeId: String?

    @ObservationIgnored private let appState: BryqoAppState
    @ObservationIgnored private var firmed: [PracticeOutcome.Firmed] = []

    init(appState: BryqoAppState, kind: Kind) {
        self.appState = appState
        self.kind = kind
    }

    var stepCount: Int { session.questions.count + (challengeId == nil ? 0 : 1) }
    var isLastStep: Bool { session.isLast && challengeId == nil }

    var stepStatuses: [LessonStatus] {
        (0..<stepCount).map { $0 < session.index ? .completed : $0 == session.index ? .available : .locked }
    }

    /// What each right answer is worth, while the day's trainings still give XP.
    var xpPerAnswer: Int? {
        guard kind == .training, appState.trainingsToday < GamificationRules.rewardedTrainingsPerDay else { return nil }
        return GamificationRules.trainingXpPerCorrect
    }

    /// Also the way to train more: another set, with what hasn't come up yet.
    func start() async {
        phase = .loading
        firmed = []
        let questions: [PracticeQuestion]
        switch kind {
        case .training:
            let training = await appState.makeTraining()
            questions = training.questions
            challengeId = training.challenge?.id
        case .review(let lesson):
            questions = await appState.makeReview(of: lesson)
        }
        guard !Task.isCancelled else { return }
        session = PracticeSession(questions: questions)
        phase = questions.isEmpty ? .noQuestions : .asking
    }

    func select(_ option: ExerciseOption) {
        session.select(option.id)
    }

    func verify() {
        let hadAnswered = session.hasAnswered
        session.verify()
        guard session.hasAnswered, !hadAnswered else { return }
        let question = session.question
        if let level = appState.recordAnswer(to: question, isCorrect: session.isCorrect) {
            firmed.append(.init(lessonTitle: lessonTitle(of: question), level: level))
        }
    }

    func advance() {
        guard phase == .asking, session.hasAnswered else { return }
        if !session.isLast {
            session.next()
        } else if let challengeId {
            phase = .challenge(challengeId)
        } else {
            finish()
        }
    }

    /// The end of the challenge: solved, seen or skipped. Its XP is already saved and only joins the total.
    func finishChallenge(isSolved: Bool, xp: Int) {
        guard case .challenge = phase else { return }
        finish(hasSolvedChallenge: isSolved, challengeXp: xp)
    }

    func lessonTitle(of question: PracticeQuestion) -> String {
        appState.lesson(for: question.lessonId)?.title ?? ""
    }

    private func finish(hasSolvedChallenge: Bool = false, challengeXp: Int = 0) {
        var outcome = PracticeOutcome(
            correctCount: session.correctCount, questionCount: session.questions.count, xp: 0, firmed: firmed
        )
        switch kind {
        case .training:
            let result = appState.completeTraining(correctCount: session.correctCount)
            outcome.xp = result.xp + challengeXp
            outcome.isPastDailyReward = result.isPastDailyReward
            outcome.hasSolvedChallenge = hasSolvedChallenge
            outcome.streakDays = appState.progress.streakDays
        case .review(let lesson):
            outcome.xp = appState.completeReview(lesson, mistakeCount: session.mistakeCount)
            outcome.reviewedLesson = lesson
        }
        phase = .done(outcome)
    }
}

/// What a finished training or review says.
struct PracticeOutcome: Equatable {
    /// A concept that has just become firm at a level.
    struct Firmed: Hashable {
        let lessonTitle: String
        let level: MasteryLevel
    }

    let correctCount: Int
    let questionCount: Int
    var xp: Int
    let firmed: [Firmed]
    /// Only in a training: a review doesn't change the streak.
    var streakDays: Int?
    var isPastDailyReward = false
    var hasSolvedChallenge = false
    /// Only in a review: the lesson that can be read again.
    var reviewedLesson: Lesson?

    var title: String { reviewedLesson == nil ? "Treino concluído!" : "Conceito revisado!" }

    var message: String {
        if hasSolvedChallenge { return "E ainda resolveu um desafio de código." }
        if isPastDailyReward && xp == 0 { return "Os quatro primeiros treinos do dia dão XP. Este foi pela prática." }
        if let reviewedLesson { return "\(reviewedLesson.title) volta no dia certo, antes de você esquecer." }
        return "Cada acerto em um dia diferente deixa a base mais firme."
    }

    var metrics: [BryqoMetric] {
        var metrics: [BryqoMetric] = []
        if xp > 0 { metrics.append(BryqoMetric(text: "+\(xp)", label: "XP ganho", tint: BryqoTheme.sun)) }
        metrics.append(BryqoMetric(
            text: "\(correctCount)/\(questionCount)", label: questionCount == 1 ? "acerto" : "acertos",
            tint: BryqoTheme.success
        ))
        if let streakDays {
            metrics.append(BryqoMetric(
                value: streakDays, label: streakDays == 1 ? "dia seguido" : "dias seguidos", tint: BryqoTheme.coral
            ))
        }
        return metrics
    }
}

extension MasteryLevel {
    var name: String {
        switch self {
        case .understand: "Entender"
        case .apply: "Aplicar"
        case .interview: "Entrevista"
        }
    }
}

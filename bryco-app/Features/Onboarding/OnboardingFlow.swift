import BryqoDomain
import Foundation

nonisolated enum OnboardingStep: Int, CaseIterable, Codable {
    case promise, demo, reveal, experience, goal, obstacle, answer, name, dailyGoal, plan

    /// Counted from 1, as shown on screen.
    var number: Int { rawValue + 1 }
}

/// The ten steps of the onboarding and what was answered in them. A plain value, so the view can
/// save it and the system closing the app in the background doesn't send anyone back to the start.
nonisolated struct OnboardingFlow: Codable, Equatable {
    private(set) var step = OnboardingStep.promise
    /// Typing stops at the limit instead of the name being cut later.
    var name = "" { didSet { name = DisplayName.limited(name) } }
    var experience: Experience?
    var goal: LearningGoal?
    var obstacle: LearningObstacle?
    var dailyGoal = DailyGoal.regular
    private var demoAnswers: [BinarySearchChoice] = []

    /// - Parameter suggestedName: the full name of the account, for whoever signed in first. The Brix
    ///   uses only the first one, and the person can still change it.
    init(suggestedName: String? = nil) {
        name = DisplayName.limited(String(suggestedName?.split(whereSeparator: \.isWhitespace).first ?? ""))
    }

    var demo: NumberGuess { NumberGuess(answers: demoAnswers) }

    /// What the step still needs, said by its button; `nil` when it can go on.
    var missing: String? {
        switch step {
        case .experience where experience == nil, .goal where goal == nil, .obstacle where obstacle == nil:
            "Escolha uma opção para continuar"
        case .name where name.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty:
            "Digite seu nome para continuar"
        case .demo where !demo.isFound:
            "Ajude o Brix a achar o número"
        default:
            nil
        }
    }

    var buttonTitle: String {
        switch step {
        case .promise: "Vamos construir"
        case .demo: "Como ele fez isso?"
        case .plan: "Quero este plano"
        default: "Continuar"
        }
    }

    mutating func answerDemo(_ choice: BinarySearchChoice) {
        var game = demo
        game.answer(choice)
        demoAnswers = game.answers
    }

    mutating func restartDemo() { demoAnswers = [] }

    mutating func advance() {
        guard missing == nil, let next = OnboardingStep(rawValue: step.rawValue + 1) else { return }
        step = next
    }

    /// Past the game, to the first question. The questions stay: the plan is made of them.
    mutating func skipDemo() { step = .experience }

    mutating func goBack() {
        step = OnboardingStep(rawValue: step.rawValue - 1) ?? step
    }

    /// The date promised is the base's, the track everyone starts with. `nil` without a catalog:
    /// better no date than a made-up one.
    func plan(units: [LearningUnit], today: CalendarDay) -> OnboardingPlan? {
        let base = units.filter { $0.track.id == Track.base.id }
        guard !base.isEmpty else { return nil }
        return OnboardingPlan(
            lessonCount: base.reduce(0) { $0 + $1.lessons.count },
            finishDate: StudyPlan(units: base, dailyGoal: dailyGoal, today: today).finishDate
        )
    }
}

nonisolated struct OnboardingPlan: Equatable {
    let lessonCount: Int
    let finishDate: CalendarDay

    /// "18 de janeiro": the plan ends in about three months, so the year would only get in the way.
    var finishText: String {
        var calendar = Calendar(identifier: .gregorian)
        calendar.locale = Locale(identifier: "pt_BR")
        let day = finishDate.day == 1 ? "1º" : "\(finishDate.day)"
        return "\(day) de \(calendar.monthSymbols[finishDate.month - 1])"
    }
}

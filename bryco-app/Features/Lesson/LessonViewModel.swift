import BryqoDomain
import Foundation
import Observation

@Observable
final class LessonViewModel {
    let lesson: Lesson

    private(set) var stepIndex: Int = 0
    private(set) var selectedOptionIds: [String] = []
    private(set) var hasAnswered: Bool = false
    private(set) var hearts: Int
    private(set) var mistakeCount: Int = 0
    private(set) var correctCount: Int = 0
    private(set) var isComplete: Bool = false
    private(set) var shakeTrigger: Int = 0

    /// Charges the app for hearts lost in this lesson, with how many were lost at once.
    @ObservationIgnored private let loseHearts: (Int) -> Void

    var currentStep: LessonStep {
        lesson.steps[stepIndex]
    }

    var isLastStep: Bool {
        stepIndex == lesson.steps.count - 1
    }

    var progress: Double {
        guard !lesson.steps.isEmpty else { return 0 }
        return Double(stepIndex) / Double(lesson.steps.count)
    }

    /// The steps as stops on the river: done, current and still ahead.
    var stepStatuses: [LessonStatus] {
        lesson.steps.indices.map { $0 < stepIndex ? .completed : $0 == stepIndex ? .available : .locked }
    }

    var isAnswerCorrect: Bool {
        guard let exercise = currentStep.exercise else { return true }
        return selectedOptionIds == exercise.correctOptionIds
    }

    var canVerify: Bool {
        guard let exercise = currentStep.exercise else { return true }
        // A half-made sequence is always wrong: verifying it would cost a heart by accident.
        if currentStep.kind == .ordering { return selectedOptionIds.count == exercise.options.count }
        return !selectedOptionIds.isEmpty
    }

    /// What the button says while there's nothing to verify yet.
    var missingAnswer: String {
        guard currentStep.kind == .ordering, let exercise = currentStep.exercise else {
            return "Escolha uma opção para continuar"
        }
        let left = exercise.options.count - selectedOptionIds.count
        return left == 1 ? "Falta 1 opção na sequência" : "Faltam \(left) opções na sequência"
    }

    /// The options as they appear on screen.
    var options: [ExerciseOption] { Self.displayedOptions(of: currentStep) }

    /// An ordering comes shuffled, and never already solved. The order depends only on the step, so
    /// it doesn't change while the learner answers.
    static func displayedOptions(of step: LessonStep) -> [ExerciseOption] {
        guard let exercise = step.exercise else { return [] }
        guard step.kind == .ordering, exercise.options.count > 1 else { return exercise.options }
        var generator = StepGenerator(stepId: step.id)
        var shuffled = exercise.options.shuffled(using: &generator)
        if shuffled.map(\.id) == exercise.correctOptionIds {
            shuffled.append(shuffled.removeFirst())
        }
        return shuffled
    }

    /// Leaving now would throw away something the learner did.
    var hasSomethingToLose: Bool { stepIndex > 0 || hasAnswered }

    /// Out of hearts with nothing left to read: the lesson stops here. While the feedback of
    /// the answer that cost the last heart is on screen, the learner can still read it.
    var isOutOfHearts: Bool {
        hearts == 0 && !hasAnswered && !isComplete
    }

    init(lesson: Lesson, initialHearts: Int, loseHearts: @escaping (Int) -> Void = { _ in }) {
        self.lesson = lesson
        self.hearts = initialHearts
        self.loseHearts = loseHearts
    }

    /// The app's count, when a heart comes back during the lesson.
    func updateHearts(_ count: Int) {
        hearts = count
    }

    func selectOption(_ option: ExerciseOption) {
        guard !hasAnswered, currentStep.exercise != nil else { return }
        switch currentStep.kind {
        case .ordering:
            if selectedOptionIds.contains(option.id) {
                selectedOptionIds.removeAll { $0 == option.id }
            } else {
                selectedOptionIds.append(option.id)
            }
        default:
            selectedOptionIds = [option.id]
        }
    }

    func verify() {
        guard currentStep.exercise != nil, !hasAnswered, canVerify else { return }
        hasAnswered = true
        if !isAnswerCorrect {
            spendHearts(1)
            mistakeCount += 1
            shakeTrigger += 1
        } else {
            correctCount += 1
        }
        BryqoAnalytics.exerciseAnswered(
            lessonId: lesson.id,
            stepId: currentStep.id,
            correct: isAnswerCorrect
        )
    }

    func advance() {
        if isLastStep {
            isComplete = true
            return
        }
        stepIndex += 1
        selectedOptionIds = []
        hasAnswered = false
    }

    /// Folds the outcome of a self-contained variable-trace step into the lesson totals,
    /// then advances. Each wrong prediction costs a heart, like a normal exercise.
    func applyTraceResult(mistakes: Int, correct: Int) {
        mistakeCount += mistakes
        correctCount += correct
        spendHearts(mistakes)
        advance()
    }

    /// Takes up to `count` hearts and reports the ones actually lost, never below zero.
    private func spendHearts(_ count: Int) {
        let lost = min(count, hearts)
        guard lost > 0 else { return }
        hearts -= lost
        loseHearts(lost)
    }
}

/// The same draws every time for a step.
private struct StepGenerator: RandomNumberGenerator {
    private var state: UInt64

    init(stepId: String) {
        // FNV-1a: `hashValue` changes at every launch.
        state = stepId.utf8.reduce(0xCBF2_9CE4_8422_2325) { ($0 ^ UInt64($1)) &* 0x100_0000_01B3 }
    }

    // SplitMix64
    mutating func next() -> UInt64 {
        state &+= 0x9E37_79B9_7F4A_7C15
        var z = state
        z = (z ^ (z >> 30)) &* 0xBF58_476D_1CE4_E5B9
        z = (z ^ (z >> 27)) &* 0x94D0_49BB_1331_11EB
        return z ^ (z >> 31)
    }
}

extension LessonStep {
    var isQuestion: Bool { exercise != nil || variableTrace != nil || binarySearch != nil }
}

extension Lesson {
    /// How many right answers it allows: one per exercise, one per traced line and one for the search.
    var questionCount: Int {
        steps.reduce(0) { count, step in
            if let trace = step.variableTrace { return count + trace.steps.count }
            return count + (step.binarySearch != nil || step.exercise != nil ? 1 : 0)
        }
    }
}

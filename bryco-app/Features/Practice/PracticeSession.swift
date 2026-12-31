import BryqoDomain

/// How a training or a review is going. A mistake costs no heart: it only shows the reason.
struct PracticeSession: Equatable {
    let questions: [PracticeQuestion]
    private(set) var index = 0
    private(set) var selectedOptionId: String?
    private(set) var hasAnswered = false
    private(set) var correctCount = 0

    /// - Parameter questions: at least one.
    init(questions: [PracticeQuestion]) {
        self.questions = questions
    }

    var question: PracticeQuestion { questions[index] }
    var isLast: Bool { index == questions.count - 1 }
    var isCorrect: Bool { selectedOptionId.map(question.exercise.correctOptionIds.contains) ?? false }
    var mistakeCount: Int { index + (hasAnswered ? 1 : 0) - correctCount }

    mutating func select(_ optionId: String) {
        guard !hasAnswered else { return }
        selectedOptionId = optionId
    }

    mutating func verify() {
        guard !hasAnswered, selectedOptionId != nil else { return }
        hasAnswered = true
        if isCorrect { correctCount += 1 }
    }

    mutating func next() {
        guard hasAnswered, !isLast else { return }
        index += 1
        selectedOptionId = nil
        hasAnswered = false
    }

    func state(of option: ExerciseOption) -> BryqoOptionState {
        BryqoOptionState(
            isSelected: option.id == selectedOptionId,
            isCorrect: question.exercise.correctOptionIds.contains(option.id), hasAnswered: hasAnswered
        )
    }
}

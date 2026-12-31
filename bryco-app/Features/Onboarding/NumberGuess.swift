import BryqoDomain

/// The onboarding's demonstration: Brix looks for the number the person has in mind with the same
/// binary search the lessons teach. The answers are enough to replay the whole game.
nonisolated struct NumberGuess: Equatable {
    static let numbers = 1...100
    /// The longest game there is, to explain the idea to someone Brix guessed too soon.
    static let longest = NumberGuess(answers: Array(repeating: .higher, count: 6) + [.equal])

    private(set) var answers: [BinarySearchChoice]
    /// How many numbers were still possible at each guess: 100, 50, 25…
    private(set) var optionsPerGuess: [Int] = []
    // The target is only in the person's head: they compare, and the engine never looks at it.
    private var search = BinarySearchState(array: Array(Self.numbers), target: 0)

    init(answers: [BinarySearchChoice] = []) {
        self.answers = []
        answers.forEach { answer($0) }
    }

    var guess: Int? { search.midValue }
    var attempts: Int { search.stepsTaken }
    var isFound: Bool { search.found }
    /// The answers contradicted each other: no number is left.
    var isContradictory: Bool { search.exhausted }

    /// Where the number can still be; `nil` when it can't be anywhere.
    var range: ClosedRange<Int>? {
        isContradictory ? nil : search.array[search.low]...search.array[search.high]
    }

    mutating func answer(_ choice: BinarySearchChoice) {
        guard let range, !isFound else { return }
        answers.append(choice)
        optionsPerGuess.append(range.count)
        search = BinarySearchEngine.apply(choice, to: search)
    }
}

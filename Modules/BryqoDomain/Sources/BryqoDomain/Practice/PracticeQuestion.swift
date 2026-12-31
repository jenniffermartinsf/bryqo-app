import Foundation

/// A quick question about a concept (a lesson), used in training and reviews.
public struct PracticeQuestion: Identifiable, Hashable, Sendable {
    /// The raw value is the one the content file uses.
    public enum Kind: String, Sendable { case singleChoice, trueFalse }

    public let id: String
    public let lessonId: String
    public let level: MasteryLevel
    public let kind: Kind
    public let exercise: Exercise

    public init(id: String, lessonId: String, level: MasteryLevel, kind: Kind, exercise: Exercise) {
        self.id = id
        self.lessonId = lessonId
        self.level = level
        self.kind = kind
        self.exercise = exercise
    }

    /// In a repetition the person should recall the answer, not its place. True or false stays put.
    public func shufflingOptions(using random: inout some RandomNumberGenerator) -> PracticeQuestion {
        guard kind != .trueFalse else { return self }
        return PracticeQuestion(
            id: id, lessonId: lessonId, level: level, kind: kind,
            exercise: Exercise(
                prompt: exercise.prompt, options: exercise.options.shuffled(using: &random),
                correctOptionIds: exercise.correctOptionIds, explanation: exercise.explanation,
                codeSnippet: exercise.codeSnippet
            )
        )
    }
}

/// How firm a concept is, from the simplest to the most demanding. The raw value is what is stored.
public enum MasteryLevel: Int, CaseIterable, Comparable, Sendable {
    case understand = 1
    case apply = 2
    case interview = 3

    public static func < (left: MasteryLevel, right: MasteryLevel) -> Bool { left.rawValue < right.rawValue }
}

/// An answer given. The history decides what hasn't shown up yet and how firm each concept is.
public struct PracticeAnswer: Equatable, Sendable {
    public let questionId: String
    public let lessonId: String
    public let level: MasteryLevel
    public let isCorrect: Bool
    public let answeredAt: Date

    public init(questionId: String, lessonId: String, level: MasteryLevel, isCorrect: Bool, answeredAt: Date) {
        self.questionId = questionId
        self.lessonId = lessonId
        self.level = level
        self.isCorrect = isCorrect
        self.answeredAt = answeredAt
    }
}

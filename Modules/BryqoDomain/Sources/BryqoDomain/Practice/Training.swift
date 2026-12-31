/// Four questions and the workshop's next open challenge, or one more question without a challenge.
/// With no questions there is no training, even with an open challenge.
public struct Training: Equatable, Sendable {
    public let questions: [PracticeQuestion]
    public let challenge: Challenge?

    public init(
        questions: [PracticeQuestion], context: PracticeContext, challenge: Challenge?,
        using random: inout some RandomNumberGenerator
    ) {
        self.challenge = challenge
        self.questions = PracticeSelector.training(
            from: questions, context: context,
            size: challenge == nil ? PracticeSelector.trainingSize : PracticeSelector.trainingSizeWithChallenge,
            using: &random
        )
        .map { $0.shufflingOptions(using: &random) }
    }
}

/// What the daily training card shows.
public enum TrainingStatus: Equatable, Sendable {
    /// No lesson done yet: training starts after the first one.
    case needsLesson
    /// The completed lessons have no questions yet: the card is hidden.
    case unavailable
    case ready(completedToday: Int)

    public init(questions: [PracticeQuestion], completedLessonIds: Set<String>, completedToday: Int) {
        if completedLessonIds.isEmpty {
            self = .needsLesson
        } else if questions.contains(where: { completedLessonIds.contains($0.lessonId) }) {
            self = .ready(completedToday: completedToday)
        } else {
            self = .unavailable
        }
    }
}

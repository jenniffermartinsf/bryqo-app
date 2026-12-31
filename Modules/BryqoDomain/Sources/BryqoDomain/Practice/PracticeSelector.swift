import Foundation

/// What the person has already done, to pick the next questions.
public struct PracticeContext: Sendable {
    public var completedLessonIds: Set<String>
    /// Concepts with a due review, the most overdue first.
    public var dueLessonIds: [String]
    public var mastery: [String: MasteryLevel]
    public var answers: [PracticeAnswer]
    public var goal: LearningGoal?
    /// Concepts of the units that come up most in interviews.
    public var interviewLessonIds: Set<String>

    public init(completedLessonIds: Set<String>, dueLessonIds: [String] = [], mastery: [String: MasteryLevel] = [:],
                answers: [PracticeAnswer] = [], goal: LearningGoal? = nil, interviewLessonIds: Set<String> = []) {
        self.completedLessonIds = completedLessonIds
        self.dueLessonIds = dueLessonIds
        self.mastery = mastery
        self.answers = answers
        self.goal = goal
        self.interviewLessonIds = interviewLessonIds
    }
}

/// Picks the questions for training and reviews. Chance only breaks ties, and tests pick the seed.
public enum PracticeSelector {
    public static let trainingSize = 5
    /// With a code challenge at the end, which takes the place of a question.
    public static let trainingSizeWithChallenge = 4
    public static let reviewSize = 4
    public static let maxPerLesson = 2
    /// Units preferred in the training of someone preparing for interviews.
    public static let interviewUnitIds: Set<String> = ["algoritmos", "big-o-notation", "recursao", "estrutura-de-dados"]

    /// The daily training, only with concepts from completed lessons. A new question always comes
    /// before a repeated one; among the repeated, the missed ones first.
    public static func training(
        from questions: [PracticeQuestion], context: PracticeContext, size: Int = trainingSize,
        using random: inout some RandomNumberGenerator
    ) -> [PracticeQuestion] {
        let available = questions.filter { context.completedLessonIds.contains($0.lessonId) }
        let history = History(context.answers)
        // Sorted first: a Set has no fixed order, and the seed must decide alone.
        let lessonIds = Set(available.map(\.lessonId)).sorted().shuffled(using: &random)
        let ranking = Dictionary(uniqueKeysWithValues: rank(lessonIds, context).enumerated().map { ($1, $0) })
        let prefersHarder = context.goal == .interviews
        let ranked = available.shuffled(using: &random).stablySorted {
            [Double(ranking[$0.lessonId]!), Double(prefersHarder ? -$0.level.rawValue : $0.level.rawValue)]
        }
        return pick(
            [ranked.filter { !history.contains($0.id) }, history.sorted(ranked.filter { history.contains($0.id) })],
            size: size
        )
        .stablySorted { [Double($0.level.rawValue)] }
    }

    /// The review of one concept: different questions about it, from the simplest to the hardest.
    public static func review(
        from questions: [PracticeQuestion], lessonId: String, answers: [PracticeAnswer],
        using random: inout some RandomNumberGenerator
    ) -> [PracticeQuestion] {
        let history = History(answers)
        let ofLesson = questions.filter { $0.lessonId == lessonId }
            .shuffled(using: &random)
            .stablySorted { [Double($0.level.rawValue)] }
        let ordered = ofLesson.filter { !history.contains($0.id) }
            + history.sorted(ofLesson.filter { history.contains($0.id) })
        return Array(ordered.prefix(reviewSize)).stablySorted { [Double($0.level.rawValue)] }
    }

    /// Due, then the least firm, then what the goal prefers, then the least trained.
    private static func rank(_ lessonIds: [String], _ context: PracticeContext) -> [String] {
        let answers = Dictionary(grouping: context.answers, by: \.lessonId)
        return lessonIds.stablySorted { id in
            let preference = switch context.goal {
            case .interviews: context.interviewLessonIds.contains(id) ? 0 : 1
            case .fillGaps: -(answers[id] ?? []).count { !$0.isCorrect }
            default: 0
            }
            return [
                context.dueLessonIds.firstIndex(of: id).map(Double.init) ?? .infinity,
                Double(context.mastery[id]?.rawValue ?? 0),
                Double(preference),
                Double(answers[id]?.count ?? 0),
            ]
        }
    }

    /// First with the limit per concept, which only gives way when there is no other question of
    /// the same kind (new or repeated).
    private static func pick(_ pools: [[PracticeQuestion]], size: Int) -> [PracticeQuestion] {
        var picked: [PracticeQuestion] = []
        for pool in pools {
            for limit in [maxPerLesson, .max] {
                for question in pool where !picked.contains(where: { $0.id == question.id }) {
                    guard picked.count < size else { return picked }
                    if picked.count(where: { $0.lessonId == question.lessonId }) < limit { picked.append(question) }
                }
            }
        }
        return picked
    }

    private struct History {
        private var last: [String: PracticeAnswer] = [:]

        init(_ answers: [PracticeAnswer]) {
            for answer in answers where last[answer.questionId].map({ $0.answeredAt < answer.answeredAt }) ?? true {
                last[answer.questionId] = answer
            }
        }

        func contains(_ questionId: String) -> Bool { last[questionId] != nil }

        /// The missed ones return first; then the ones not seen for the longest time.
        func sorted(_ seen: [PracticeQuestion]) -> [PracticeQuestion] {
            seen.stablySorted {
                let answer = last[$0.id]!
                return [answer.isCorrect ? 1 : 0, answer.answeredAt.timeIntervalSinceReferenceDate]
            }
        }
    }
}

private extension Array {
    /// Sorts by a list of criteria, each one breaking the ties of the one before. What is still
    /// tied keeps its order, which `sort` doesn't promise.
    func stablySorted(by keys: (Element) -> [Double]) -> [Element] {
        enumerated()
            .map { (keys: keys($1) + [Double($0)], element: $1) }
            .sorted { $0.keys.lexicographicallyPrecedes($1.keys) }
            .map(\.element)
    }
}

import Foundation

/// A level becomes firm with `correctAnswers` right answers in it, on at least `distinctDays` days:
/// getting everything right at once shows recent memory, not a foundation. Levels firm in order.
public enum MasteryRules {
    public static let correctAnswers = 3
    public static let distinctDays = 2

    /// The highest level already firm with these answers; `nil` if none.
    public static func levelReached(_ answers: [PracticeAnswer], in timeZone: TimeZone) -> MasteryLevel? {
        MasteryLevel.allCases.prefix { level in
            let correct = answers.filter { $0.level == level && $0.isCorrect }
            return correct.count >= correctAnswers
                && Set(correct.map { CalendarDay($0.answeredAt, in: timeZone) }).count >= distinctDays
        }.last
    }

    /// Mastery never goes down: the higher side wins.
    public static func merge(
        _ local: [String: MasteryLevel], _ remote: [String: MasteryLevel]
    ) -> [String: MasteryLevel] {
        local.merging(remote, uniquingKeysWith: max)
    }
}

import Foundation

/// What the person has already done in a challenge. `failures` counts the runs that didn't pass
/// since the last solution seen.
public struct ChallengeProgress: Equatable, Sendable {
    public static let hintAfter = 2
    public static let solutionAfter = 4

    public let challengeId: String
    public var failures: Int
    public var solvedAt: Date?
    public var revealedAt: Date?

    public init(challengeId: String, failures: Int = 0, solvedAt: Date? = nil, revealedAt: Date? = nil) {
        self.challengeId = challengeId
        self.failures = failures
        self.solvedAt = solvedAt
        self.revealedAt = revealedAt
    }

    public var isSolved: Bool { solvedAt != nil }
    public var canSeeHint: Bool { failures >= Self.hintAfter }
    public var canSeeSolution: Bool { failures >= Self.solutionAfter }

    /// Whoever saw the solution today tries again tomorrow, for XP: copying it right away doesn't teach.
    public func isResting(on today: CalendarDay, in timeZone: TimeZone) -> Bool {
        guard !isSolved, let revealedAt else { return false }
        return CalendarDay(revealedAt, in: timeZone) == today
    }

    public mutating func fail() {
        failures += 1
    }

    /// Showing the solution restarts the count for the next time.
    public mutating func reveal(at now: Date) {
        failures = 0
        revealedAt = now
    }

    /// Records a run that passed. The XP is `nil` when the solution was seen today: building what
    /// was just shown doesn't solve the challenge, which comes back tomorrow.
    public mutating func solve(at now: Date, in timeZone: TimeZone) -> Int? {
        guard !isResting(on: CalendarDay(now, in: timeZone), in: timeZone) else { return nil }
        let xp = isSolved ? 0 : GamificationRules.challengeXp
        failures = 0
        solvedAt = solvedAt ?? now
        return xp
    }
}

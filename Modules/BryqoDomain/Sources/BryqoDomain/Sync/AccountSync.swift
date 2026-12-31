import Foundation

/// What the cloud keeps in `users/{uid}`.
public struct CloudBackup: Equatable, Sendable {
    public var state: UserState
    public var reviews: [ReviewState]
    public var mastery: [String: MasteryLevel]
    public var solvedChallengeIds: Set<String>

    public init(state: UserState = UserState(), reviews: [ReviewState] = [], mastery: [String: MasteryLevel] = [:],
                solvedChallengeIds: Set<String> = []) {
        self.state = state
        self.reviews = reviews
        self.mastery = mastery
        self.solvedChallengeIds = solvedChallengeIds
    }
}

/// What the device keeps and the cloud also needs.
public struct LearnerData: Equatable, Sendable {
    public var state: UserState
    public var reviews: [ReviewState]
    public var mastery: [String: MasteryLevel]
    public var challenges: [String: ChallengeProgress]

    public init(state: UserState = UserState(), reviews: [ReviewState] = [], mastery: [String: MasteryLevel] = [:],
                challenges: [String: ChallengeProgress] = [:]) {
        self.state = state
        self.reviews = reviews
        self.mastery = mastery
        self.challenges = challenges
    }

    public var backup: CloudBackup {
        CloudBackup(
            state: state, reviews: reviews, mastery: mastery,
            solvedChallengeIds: Set(challenges.values.filter(\.isSolved).map(\.challengeId))
        )
    }
}

/// Joins the device with the backup of the signed-in account.
///
/// - Same account (or progress with no owner yet): both sides add up.
/// - Another account: the progress of who signed out never enters the new account. The cloud's
///   wins, or a fresh start if there is no backup yet.
public enum AccountSync {
    /// - Parameter remote: `nil` when the server confirmed there is no backup.
    public static func reconcile(
        local: LearnerData, remote: CloudBackup?, isSameOwner: Bool, today: CalendarDay, now: Date
    ) -> LearnerData {
        // The profile on the device only stays if the new account doesn't have one.
        var base = isSameOwner ? local : LearnerData()
        let remote = remote ?? CloudBackup(state: base.state)
        base.state = ProgressMerge.merge(local: base.state, remote: remote.state, today: today)
        base.state.profile = base.state.profile ?? local.state.profile
        base.reviews = ReviewMerge.merge(local: base.reviews, remote: remote.reviews)
        base.mastery = MasteryRules.merge(base.mastery, remote.mastery)
        // Solved on any device is solved; its XP already came with the progress.
        for id in remote.solvedChallengeIds where base.challenges[id]?.isSolved != true {
            var progress = base.challenges[id] ?? ChallengeProgress(challengeId: id)
            progress.failures = 0
            progress.solvedAt = now
            base.challenges[id] = progress
        }
        return base
    }
}

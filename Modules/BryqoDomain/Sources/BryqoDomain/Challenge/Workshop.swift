import Foundation

/// Brix's workshop: every challenge, in the content's order, with what the person can already do.
public struct Workshop: Equatable, Sendable {
    public let items: [WorkshopItem]

    /// A challenge opens when every lesson it depends on is done. Someone who already knows the
    /// basics starts with all of them open.
    public init(
        challenges: [Challenge], units: [LearningUnit], user: UserState,
        progress: [String: ChallengeProgress], today: CalendarDay, timeZone: TimeZone
    ) {
        let titles = Dictionary(units.flatMap(\.lessons).map { ($0.id, $0.title) }, uniquingKeysWith: { first, _ in first })
        items = challenges.map { challenge in
            let missing = challenge.lessonIds.filter { !user.progress.completedLessonIds.contains($0) }
            let done = progress[challenge.id]
            let status: ChallengeStatus = if done?.isSolved == true {
                .solved
            } else if user.opensAllUnits || missing.isEmpty {
                .open
            } else {
                .locked
            }
            return WorkshopItem(
                challenge: challenge,
                status: status,
                missingLessonTitles: status == .locked ? missing.map { titles[$0] ?? $0 } : [],
                isResting: done?.isResting(on: today, in: timeZone) == true
            )
        }
    }

    public var solvedCount: Int { items.count { $0.status == .solved } }

    /// The training's challenge: the first open one that isn't resting.
    public var next: Challenge? { items.first { $0.status == .open && !$0.isResting }?.challenge }
}

public struct WorkshopItem: Identifiable, Equatable, Sendable {
    public let challenge: Challenge
    public let status: ChallengeStatus
    /// The lessons still missing for it to open; empty when it is open.
    public let missingLessonTitles: [String]
    /// The solution was seen today: it counts again tomorrow.
    public let isResting: Bool

    public var id: String { challenge.id }
}

public enum ChallengeStatus: Sendable { case locked, open, solved }

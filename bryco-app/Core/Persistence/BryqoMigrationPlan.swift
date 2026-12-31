import BryqoDomain
import Foundation
import SwiftData
import Synchronization

enum BryqoMigrationPlan: SchemaMigrationPlan {
    static var schemas: [any VersionedSchema.Type] {
        [BryqoSchemaV1.self, BryqoSchemaV2.self, BryqoSchemaV3.self, BryqoSchemaV4.self, BryqoSchemaV5.self, BryqoSchemaV6.self,
         BryqoSchemaV7.self]
    }
    static var stages: [MigrationStage] {
        [
            MigrationStage.lightweight(fromVersion: BryqoSchemaV1.self, toVersion: BryqoSchemaV2.self),
            MigrationStage.lightweight(fromVersion: BryqoSchemaV2.self, toVersion: BryqoSchemaV3.self),
            MigrationStage.lightweight(fromVersion: BryqoSchemaV3.self, toVersion: BryqoSchemaV4.self),
            MigrationStage.lightweight(fromVersion: BryqoSchemaV4.self, toVersion: BryqoSchemaV5.self),
            migrateV5toV6,
            migrateV6toV7
        ]
    }

    /// Moves review states out of the V5 JSON blob into one `LessonReview` row each.
    /// `willMigrate` still sees the V5 models, so it reads the blob; `didMigrate` runs on the
    /// V6 store, where the new rows can be inserted.
    static let migrateV5toV6 = MigrationStage.custom(
        fromVersion: BryqoSchemaV5.self,
        toVersion: BryqoSchemaV6.self,
        willMigrate: { context in
            let users = try context.fetch(FetchDescriptor<BryqoSchemaV5.PersistedUserState>())
            ReviewMigrationBuffer.pending = users.flatMap { ReviewMigrationBuffer.decode($0.reviewStatesData) }
        },
        didMigrate: { context in
            var seen = Set<String>()
            for state in ReviewMigrationBuffer.pending where seen.insert(state.lessonId).inserted {
                context.insert(BryqoSchemaV6.LessonReview(state))
            }
            ReviewMigrationBuffer.pending = []
            try context.save()
        }
    )

    /// The last study date becomes an ISO day and starts the history: the days of the current
    /// streak, and the XP of the last one. The onboarding texts become the codes both apps use.
    static let migrateV6toV7 = MigrationStage.custom(
        fromVersion: BryqoSchemaV6.self,
        toVersion: BryqoSchemaV7.self,
        willMigrate: { context in
            let user = try context.fetch(FetchDescriptor<BryqoSchemaV6.PersistedUserState>()).first
            LastActivityBuffer.pending = user?.lastActivityDate.map { CalendarDay($0, in: .current) }
        },
        didMigrate: { context in
            if let user = try context.fetch(FetchDescriptor<BryqoSchemaV7.PersistedUserState>()).first {
                if let last = LastActivityBuffer.pending {
                    user.lastActivityDay = last.iso
                    user.activityDays = (0..<min(max(user.streakDays, 1), 3650)).map { last.adding(days: -$0).iso }.reversed()
                    if user.dailyXpEarned > 0 {
                        user.xpByDay = BryqoSchemaV7.PersistedUserState.encoded(xpByDate: [last: user.dailyXpEarned])
                    }
                }
                user.experience = user.experience.map(LegacyOnboardingChoice.experience)
                user.goal = user.goal.map(LegacyOnboardingChoice.goal)
            }
            LastActivityBuffer.pending = nil
            try context.save()
        }
    )
}

/// Carries the last study day between the two halves of the V6 → V7 migration. Behind a lock for
/// the same reason as `ReviewMigrationBuffer`.
nonisolated enum LastActivityBuffer {
    private static let storage = Mutex<CalendarDay?>(nil)

    static var pending: CalendarDay? {
        get { storage.withLock { $0 } }
        set { storage.withLock { $0 = newValue } }
    }
}

/// Carries decoded review states between the two halves of the V5 → V6 migration.
nonisolated enum ReviewMigrationBuffer {
    /// SwiftData may run the two migration closures off the main actor, so the hand-off is
    /// guarded by a lock instead of relying on them running on one thread.
    private static let storage = Mutex<[ReviewState]>([])

    static var pending: [ReviewState] {
        get { storage.withLock { $0 } }
        set { storage.withLock { $0 = newValue } }
    }

    static func decode(_ data: Data) -> [ReviewState] {
        guard !data.isEmpty else { return [] }
        return (try? JSONDecoder().decode([ReviewState].self, from: data)) ?? []
    }
}

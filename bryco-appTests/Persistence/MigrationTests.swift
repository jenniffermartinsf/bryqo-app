import BryqoDomain
import Foundation
import SwiftData
import Testing
@testable import bryco_app

/// Opens a real store of an older version on disk, then reopens it with the current migration
/// plan, to prove that people updating the app keep what they had.
@MainActor
@Suite("Store migration")
struct MigrationTests {

    private func makeStoreURL() throws -> URL {
        let folder = FileManager.default.temporaryDirectory
            .appendingPathComponent("bryqo-migration-\(UUID().uuidString)", isDirectory: true)
        try FileManager.default.createDirectory(at: folder, withIntermediateDirectories: true)
        return folder.appendingPathComponent("default.store")
    }

    /// Writes a V5 store whose user carries `states` as the old JSON blob.
    private func writeV5Store(at url: URL, states: [ReviewState], xp: Int = 0) throws {
        let schema = Schema(versionedSchema: BryqoSchemaV5.self)
        let container = try ModelContainer(for: schema, configurations: ModelConfiguration(schema: schema, url: url))
        let context = ModelContext(container)
        let user = BryqoSchemaV5.PersistedUserState()
        user.xp = xp
        user.reviewStatesData = try JSONEncoder().encode(states)
        context.insert(user)
        try context.save()
    }

    private func openMigrated(at url: URL) throws -> ModelContainer {
        let schema = Schema(versionedSchema: CurrentBryqoSchema.self)
        return try ModelContainer(
            for: schema,
            migrationPlan: BryqoMigrationPlan.self,
            configurations: ModelConfiguration(schema: schema, url: url)
        )
    }

    @Test("Each review in the old JSON becomes its own row, with every field kept")
    func migratesReviewsIntoRows() throws {
        let url = try makeStoreURL()
        let due = Date(timeIntervalSince1970: 1_700_000_000)
        let states = [
            ReviewState(lessonId: "a", repetitions: 2, easeFactor: 2.6, intervalDays: 6,
                        lastReviewedAt: due.addingTimeInterval(-86_400 * 6), nextReviewAt: due),
            ReviewState(lessonId: "b", repetitions: 1, easeFactor: 2.36, intervalDays: 1,
                        lastReviewedAt: due, nextReviewAt: due.addingTimeInterval(86_400))
        ]
        try writeV5Store(at: url, states: states, xp: 120)

        let container = try openMigrated(at: url)
        let context = container.mainContext

        let rows = try context.fetch(FetchDescriptor<LessonReview>(sortBy: [SortDescriptor(\.lessonId)]))
        #expect(rows.map(\.reviewState) == states)

        let user = try #require(try context.fetch(FetchDescriptor<PersistedUserState>()).first)
        #expect(user.xp == 120)
    }

    @Test("A user without reviews migrates with no rows")
    func migratesEmptyBlob() throws {
        let url = try makeStoreURL()
        try writeV5Store(at: url, states: [])

        let container = try openMigrated(at: url)

        #expect(try container.mainContext.fetchCount(FetchDescriptor<LessonReview>()) == 0)
        #expect(try container.mainContext.fetchCount(FetchDescriptor<PersistedUserState>()) == 1)
    }

    // MARK: - V6 → V7

    private func writeV6Store(at url: URL, _ edit: (BryqoSchemaV6.PersistedUserState) -> Void) throws {
        let schema = Schema(versionedSchema: BryqoSchemaV6.self)
        let container = try ModelContainer(for: schema, configurations: ModelConfiguration(schema: schema, url: url))
        let context = ModelContext(container)
        let user = BryqoSchemaV6.PersistedUserState()
        edit(user)
        context.insert(user)
        try context.save()
    }

    @Test("The streak becomes the study history, and the texts become codes")
    func activityHistory() throws {
        let url = try makeStoreURL()
        let last = try #require(CalendarDay(iso: "2026-12-02"))
        try writeV6Store(at: url) { user in
            user.xp = 300
            user.streakDays = 3
            user.dailyXpEarned = 25
            user.lastActivityDate = last.date(atHour: 21, in: .current)
            user.completedLessonIds = ["a", "b"]
            user.displayName = "Ana"
            user.experience = "Sei o básico"
            user.goal = "Me preparar para entrevistas"
        }

        let container = try openMigrated(at: url)   // the row only lives as long as its container
        let user = try #require(try container.mainContext.fetch(FetchDescriptor<PersistedUserState>()).first)
        let state = user.userState

        #expect(state.progress.xp == 300)
        #expect(state.progress.completedLessonIds == ["a", "b"])
        #expect(state.progress.lastActivityDate == last)
        #expect(state.progress.activityDates == [last, last.adding(days: -1), last.adding(days: -2)])
        #expect(state.progress.xpByDate == [last: 25])
        #expect(state.profile?.experience == Experience.knowsBasics.rawValue)
        #expect(state.profile?.goal == LearningGoal.interviews.rawValue)
    }

    @Test("Someone who never studied migrates with an empty history")
    func noHistory() throws {
        let url = try makeStoreURL()
        try writeV6Store(at: url) { _ in }

        let container = try openMigrated(at: url)   // the row only lives as long as its container
        let user = try #require(try container.mainContext.fetch(FetchDescriptor<PersistedUserState>()).first)

        #expect(user.userState.profile == nil)
        #expect(user.userState.progress.lastActivityDate == nil)
        #expect(user.userState.progress.activityDates.isEmpty)
    }

    @Test("Every value survives a round trip through the store")
    func roundTrip() throws {
        let day = try #require(CalendarDay(iso: "2026-12-14"))
        let state = UserState(
            profile: OnboardingProfile(displayName: "Ana", experience: "learning", goal: "interviews",
                                       dailyGoalMinutes: 15, accountCreatedDate: Date(timeIntervalSince1970: 1_000)),
            progress: UserProgress(
                completedLessonIds: ["a"], xp: 10, streakDays: 2, earnedMaterials: ["M", "N"], hearts: 3,
                lastActivityDate: day, earnedAchievementIds: ["first_lesson"], perfectLessonCount: 1, streakFreezeCount: 2,
                dailyMinutesStudied: 4, dailyXpEarned: 5, heartsUpdatedAt: Date(timeIntervalSince1970: 2_000),
                activityDates: [day, day.adding(days: -1)], xpByDate: [day: 5]
            )
        )
        let row = PersistedUserState()
        row.apply(state)

        #expect(row.userState == state)
    }
}

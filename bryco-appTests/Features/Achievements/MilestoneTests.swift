import BryqoDomain
import Testing
@testable import bryco_app

@Suite("Milestones")
struct MilestoneTests {
    @Test("Earned ones come first, and the count never passes the target")
    func order() throws {
        let progress = UserProgress(completedLessonIds: ["a", "b"], xp: 30, streakDays: 9, earnedAchievementIds: ["lessons_5"])
        let list = Milestone.list(progress: progress)

        #expect(list.count == Achievement.all.count)
        #expect(list.first?.id == "lessons_5")
        let streak = try #require(list.first { $0.id == "streak_3" })
        #expect(streak.current == 3)
        #expect(streak.target == 3)
    }

    @Test("Every achievement has a target of its own: a finished learner reaches them all")
    func targets() {
        let progress = UserProgress(
            completedLessonIds: Set((0..<10).map(String.init)), xp: 500, streakDays: 7,
            earnedMaterials: Array(repeating: "Madeira", count: 5), perfectLessonCount: 1
        )
        #expect(Milestone.list(progress: progress).allSatisfy { $0.current == $0.target })
    }
}

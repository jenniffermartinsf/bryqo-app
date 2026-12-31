import Foundation
import Testing
@testable import BryqoDomain

@Suite("Gamification rules")
struct GamificationRulesTests {
    private let today = day("2026-12-11")
    private var yesterday: CalendarDay { today.adding(days: -1) }
    private let now = at("2026-12-11", 12)
    private let lesson = TestContent.lesson("l1", xp: 20)

    private func complete(_ progress: UserProgress, _ lesson: Lesson? = nil, mistakes: Int = 0) -> GamificationRules.Outcome {
        GamificationRules.completeLesson(progress, lesson: lesson ?? self.lesson, mistakeCount: mistakes, today: today, now: now)
    }

    // MARK: - Streak

    @Test("The first lesson starts a streak of one")
    func firstLesson() {
        let progress = complete(UserProgress()).progress
        #expect(progress.streakDays == 1)
        #expect(progress.lastActivityDate == today)
    }

    @Test("A lesson the day after grows the streak and reports the milestone")
    func nextDay() {
        let outcome = complete(UserProgress(streakDays: 6, lastActivityDate: yesterday))
        #expect(outcome.progress.streakDays == 7)
        #expect(outcome.streakMilestone == 7)
    }

    @Test("A second lesson on the same day keeps the streak")
    func sameDay() {
        let outcome = complete(UserProgress(streakDays: 3, lastActivityDate: today))
        #expect(outcome.progress.streakDays == 3)
        #expect(outcome.streakMilestone == nil)
    }

    @Test("Each lesson day is kept in the study history")
    func history() {
        let earlier = today.adding(days: -4)
        let first = complete(UserProgress(streakDays: 1, lastActivityDate: earlier, activityDates: [earlier])).progress
        #expect(first.activityDates == [earlier, today])
        #expect(complete(first, TestContent.lesson("l2")).progress.activityDates == [earlier, today])
    }

    @Test("A missed day uses a freeze instead of resetting, and isn't a study day")
    func freeze() {
        let progress = UserProgress(streakDays: 5, lastActivityDate: today.adding(days: -3), streakFreezeCount: 1)
        let decayed = GamificationRules.applyStreakDecay(progress, today: today)
        #expect(decayed.streakDays == 5)
        #expect(decayed.streakFreezeCount == 0)
        #expect(decayed.lastActivityDate == yesterday)
        #expect(decayed.activityDates.isEmpty)
    }

    @Test("A missed day without freezes resets the streak")
    func reset() {
        let progress = UserProgress(streakDays: 5, lastActivityDate: today.adding(days: -2), streakFreezeCount: 0)
        #expect(GamificationRules.applyStreakDecay(progress, today: today).streakDays == 0)
    }

    @Test("Studying yesterday isn't a missed day, even across a leap day")
    func noDecay() {
        let progress = UserProgress(streakDays: 5, lastActivityDate: yesterday)
        #expect(GamificationRules.applyStreakDecay(progress, today: today) == progress)
        let leap = UserProgress(streakDays: 2, lastActivityDate: day("2028-02-29"), streakFreezeCount: 0)
        #expect(GamificationRules.applyStreakDecay(leap, today: day("2028-03-01")) == leap)
    }

    @Test("The streak is at risk while today has no study")
    func atRisk() {
        #expect(GamificationRules.isStreakAtRisk(UserProgress(streakDays: 2, lastActivityDate: yesterday), today: today))
        #expect(!GamificationRules.isStreakAtRisk(UserProgress(streakDays: 2, lastActivityDate: today), today: today))
        #expect(!GamificationRules.isStreakAtRisk(UserProgress(), today: today))
    }

    // MARK: - Hearts

    @Test("Hearts come back one every thirty minutes, up to five")
    func regeneration() {
        let two = UserProgress(hearts: 2, heartsUpdatedAt: now)
        let later = GamificationRules.applyHeartRegeneration(two, now: now + 65 * 60)
        #expect(later.hearts == 4)
        #expect(later.heartsUpdatedAt == now + 60 * 60)
        #expect(GamificationRules.applyHeartRegeneration(two, now: now + 36_000).hearts == 5)
    }

    @Test("Losing several hearts takes them at once, never below zero")
    func losing() {
        let progress = GamificationRules.loseHearts(UserProgress(hearts: 5), count: 3, now: now)
        #expect(progress.hearts == 2)
        #expect(progress.heartsUpdatedAt == now)
        #expect(GamificationRules.loseHearts(progress, count: 10, now: now).hearts == 0)
    }

    @Test("A perfect lesson gives a heart back; one with mistakes costs one")
    func lessonHearts() {
        let perfect = complete(UserProgress(hearts: 3)).progress
        #expect(perfect.hearts == 4)
        #expect(perfect.perfectLessonCount == 1)
        #expect(complete(UserProgress(hearts: 3), mistakes: 2).progress.hearts == 2)
    }

    // MARK: - XP, daily goal and achievements

    @Test("A lesson adds XP, daily XP, its material and achievements")
    func rewards() {
        let progress = complete(UserProgress()).progress
        #expect(progress.xp == 20)
        #expect(progress.dailyXpEarned == 20)
        #expect(progress.earnedMaterials == [lesson.materialReward])
        #expect(progress.earnedAchievementIds == ["first_lesson", "perfect"])
    }

    @Test("Repeating a completed lesson changes nothing")
    func repeating() {
        let done = complete(UserProgress()).progress
        #expect(complete(done).progress == done)
    }

    @Test("The daily goal starts over on a new day")
    func newDay() {
        let progress = UserProgress(streakDays: 1, lastActivityDate: yesterday, dailyXpEarned: 40)
        #expect(GamificationRules.startNewDayIfNeeded(progress, today: today).dailyXpEarned == 0)
        #expect(GamificationRules.startNewDayIfNeeded(progress, today: yesterday).dailyXpEarned == 40)
        #expect(complete(progress).progress.dailyXpEarned == 20)
    }

    @Test("Only a review without mistakes gives XP")
    func review() {
        #expect(GamificationRules.completeReview(UserProgress(), mistakeCount: 0, today: today).xp == 5)
        #expect(GamificationRules.completeReview(UserProgress(), mistakeCount: 1, today: today).xp == 0)
    }

    @Test("Lessons and reviews add their XP to the day")
    func xpByDate() {
        let progress = GamificationRules.completeReview(complete(UserProgress()).progress, mistakeCount: 0, today: today)
        #expect(progress.xpByDate == [today: 25])
    }

    @Test("Reviews before the first lesson of the day keep adding to the daily goal")
    func reviewsBeforeLesson() {
        let start = UserProgress(streakDays: 1, lastActivityDate: yesterday, dailyXpEarned: 40)
        let one = GamificationRules.completeReview(start, mistakeCount: 0, today: today)
        let two = GamificationRules.completeReview(one, mistakeCount: 0, today: today)
        #expect(two.dailyXpEarned == 10)
        #expect(GamificationRules.startNewDayIfNeeded(two, today: today).dailyXpEarned == 10)
        #expect(complete(two).progress.dailyXpEarned == 30)
    }

    // MARK: - Practice

    @Test("A training grows the streak and gives XP without touching hearts")
    func training() {
        let start = UserProgress(streakDays: 5, hearts: 3, lastActivityDate: yesterday)
        let xp = GamificationRules.trainingXp(correctCount: 4, trainingNumber: 1)
        let progress = GamificationRules.completePractice(start, xp: xp, today: today).progress
        #expect([progress.streakDays, progress.xp, progress.dailyXpEarned, progress.hearts] == [6, 12, 12, 3] as [Int])
        #expect(progress.activityDates == [today])
        #expect(progress.xpByDate == [today: 12])
    }

    @Test("Only the first four trainings of a day give XP")
    func rewardedTrainings() {
        #expect((1...5).map { GamificationRules.trainingXp(correctCount: 5, trainingNumber: $0) } == [15, 15, 15, 15, 0])
    }

    @Test("A training with no right answer still counts as a study day")
    func trainingWithoutXp() {
        let start = UserProgress(streakDays: 5, lastActivityDate: yesterday)
        let progress = GamificationRules.completePractice(start, xp: 0, today: today).progress
        #expect(progress.streakDays == 6)
        #expect(progress.xpByDate.isEmpty)
    }

    @Test("Levels follow the thresholds")
    func levels() {
        #expect(Level(xp: 0).number == 1)
        #expect(Level(xp: 100).number == 2)
        #expect(Level(xp: 250).name == "Desenvolvedor")
        #expect(Level(xp: 175).progress == 0.5)
        #expect(Level(xp: 50_000).number == 10)
    }
}

@Suite("Display name")
struct DisplayNameTests {
    @Test("Trims spaces and falls back to the default")
    func trimming() {
        #expect(DisplayName.sanitize("  Ana  ") == "Ana")
        #expect(DisplayName.sanitize("   ") == DisplayName.fallback)
    }

    @Test("Caps long names without splitting an emoji")
    func limit() {
        #expect(DisplayName.sanitize(String(repeating: "a", count: 100)).count == DisplayName.maxLength)
        // Each 👩‍💻 has 3 scalars: 13 whole ones fit.
        #expect(DisplayName.sanitize(String(repeating: "👩‍💻", count: 30)) == String(repeating: "👩‍💻", count: 13))
    }
}

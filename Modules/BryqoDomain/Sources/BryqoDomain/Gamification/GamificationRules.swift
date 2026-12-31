import Foundation

/// XP, hearts, streak, daily goal and achievements: the same rules as the Android app.
///
/// Pure functions: they take the progress and the current day or time and return the new
/// progress. Nothing here reads the clock, so tests can pick any day.
public enum GamificationRules {
    public static let heartRegenInterval: TimeInterval = 30 * 60
    public static let reviewXp = 5
    public static let trainingXpPerCorrect = 3
    /// Only the first time each challenge is solved.
    public static let challengeXp = 10
    /// Trainings a day that give XP. More is welcome, it just doesn't become point farming.
    public static let rewardedTrainingsPerDay = 4
    public static let streakMilestones: Set<Int> = [7, 30, 100]

    // MARK: - New day

    /// Resets the daily goal when the last study was before today.
    public static func startNewDayIfNeeded(_ progress: UserProgress, today: CalendarDay) -> UserProgress {
        guard let last = progress.lastActivityDate, last != today else { return progress }
        // A review gives XP without counting as a study day: what was earned today stays.
        var next = progress
        next.dailyXpEarned = progress.xpByDate[today] ?? 0
        next.dailyMinutesStudied = 0
        return next
    }

    /// Spends a freeze (or resets the streak) when more than one day was missed.
    public static func applyStreakDecay(_ progress: UserProgress, today: CalendarDay) -> UserProgress {
        let yesterday = today.adding(days: -1)
        guard let last = progress.lastActivityDate, progress.streakDays > 0, last < yesterday else { return progress }
        var next = progress
        if progress.streakFreezeCount > 0 {
            next.streakFreezeCount -= 1
            next.lastActivityDate = yesterday   // the freeze covers the missed day
        } else {
            next.streakDays = 0
        }
        return next
    }

    public static func isStreakAtRisk(_ progress: UserProgress, today: CalendarDay) -> Bool {
        guard progress.streakDays > 0, let last = progress.lastActivityDate else { return false }
        return last != today
    }

    // MARK: - Hearts

    /// +1 heart per `heartRegenInterval`; the baseline moves only by the time used.
    public static func applyHeartRegeneration(_ progress: UserProgress, now: Date) -> UserProgress {
        guard progress.hearts < UserProgress.maxHearts else { return progress }
        let intervals = (now.timeIntervalSince(progress.heartsUpdatedAt) / heartRegenInterval).rounded(.down)
        guard intervals >= 1 else { return progress }
        let missing = UserProgress.maxHearts - progress.hearts
        let gained = intervals >= Double(missing) ? missing : Int(intervals)
        var next = progress
        next.hearts += gained
        next.heartsUpdatedAt += Double(gained) * heartRegenInterval
        return next
    }

    /// When the next heart finishes regenerating; `nil` with full hearts.
    public static func nextHeartAt(_ progress: UserProgress) -> Date? {
        progress.hearts >= UserProgress.maxHearts ? nil : progress.heartsUpdatedAt + heartRegenInterval
    }

    /// Takes `count` hearts at once: a step with several mistakes charges them together.
    public static func loseHearts(_ progress: UserProgress, count: Int, now: Date) -> UserProgress {
        let lost = min(count, progress.hearts)
        guard lost > 0 else { return progress }
        var next = progress
        next.hearts -= lost
        next.heartsUpdatedAt = now
        return next
    }

    // MARK: - Study

    /// The progress after a lesson or training, and the streak milestone reached, if any.
    public struct Outcome: Equatable, Sendable {
        public let progress: UserProgress
        public let streakMilestone: Int?
    }

    /// A new lesson: XP, material, hearts, streak, daily goal and achievements.
    /// Repeating a completed lesson changes nothing.
    public static func completeLesson(
        _ progress: UserProgress, lesson: Lesson, mistakeCount: Int, today: CalendarDay, now: Date
    ) -> Outcome {
        guard !progress.completedLessonIds.contains(lesson.id) else {
            return Outcome(progress: progress, streakMilestone: nil)
        }
        var next = progress
        next.completedLessonIds.insert(lesson.id)
        next.xp += lesson.xpReward
        next.earnedMaterials.append(lesson.materialReward)
        if mistakeCount == 0 {
            // A flawless lesson gives a heart back; the others keep regenerating from where they were.
            next.perfectLessonCount += 1
            next.hearts = min(next.hearts + 1, UserProgress.maxHearts)
        } else {
            next = loseHearts(next, count: 1, now: now)
        }

        let milestone = countStudyDay(&next, today: today)
        addXpOfDay(lesson.xpReward, to: &next, today: today)
        return Outcome(progress: evaluateAchievements(next), streakMilestone: milestone)
    }

    /// Spaced review: only one without mistakes gives XP. The streak doesn't change.
    public static func completeReview(_ progress: UserProgress, mistakeCount: Int, today: CalendarDay) -> UserProgress {
        var next = startNewDayIfNeeded(progress, today: today)
        guard mistakeCount == 0 else { return next }
        next.xp += reviewXp
        addXpOfDay(reviewXp, to: &next, today: today)
        return next
    }

    /// XP of a training: per right answer, only in the first `rewardedTrainingsPerDay` of the day.
    public static func trainingXp(correctCount: Int, trainingNumber: Int) -> Int {
        trainingNumber <= rewardedTrainingsPerDay ? correctCount * trainingXpPerCorrect : 0
    }

    /// Daily training or solved challenge: a study day even with no XP, and never costs hearts.
    public static func completePractice(_ progress: UserProgress, xp: Int, today: CalendarDay) -> Outcome {
        var next = progress
        let milestone = countStudyDay(&next, today: today)
        next.xp += xp
        addXpOfDay(xp, to: &next, today: today)
        return Outcome(progress: evaluateAchievements(next), streakMilestone: milestone)
    }

    public static func evaluateAchievements(_ progress: UserProgress) -> UserProgress {
        let lessons = progress.completedLessonIds.count
        let rules: [(id: String, isEarned: Bool)] = [
            ("first_lesson", lessons >= 1),
            ("lessons_5", lessons >= 5),
            ("lessons_10", lessons >= 10),
            ("streak_3", progress.streakDays >= 3),
            ("streak_7", progress.streakDays >= 7),
            ("xp_100", progress.xp >= 100),
            ("xp_500", progress.xp >= 500),
            ("perfect", progress.perfectLessonCount >= 1),
            ("materials_5", progress.earnedMaterials.count >= 5),
            ("level_3", Level(xp: progress.xp).number >= 3),
        ]
        var next = progress
        next.earnedAchievementIds.formUnion(rules.filter(\.isEarned).map(\.id))
        return next
    }

    // MARK: - Private

    private static func addXpOfDay(_ amount: Int, to progress: inout UserProgress, today: CalendarDay) {
        guard amount > 0 else { return }
        progress.dailyXpEarned += amount
        progress.xpByDate[today, default: 0] += amount
    }

    /// Updates the streak and the study history; returns the milestone just reached, if any.
    private static func countStudyDay(_ progress: inout UserProgress, today: CalendarDay) -> Int? {
        progress.activityDates.insert(today)
        guard let last = progress.lastActivityDate else {
            progress.streakDays = 1
            progress.lastActivityDate = today
            return nil
        }
        guard last != today else { return nil }

        progress.dailyXpEarned = progress.xpByDate[today] ?? 0
        progress.lastActivityDate = today
        if last == today.adding(days: -1) {
            progress.streakDays += 1
            return streakMilestones.contains(progress.streakDays) ? progress.streakDays : nil
        }
        if progress.streakFreezeCount > 0 {
            progress.streakFreezeCount -= 1
        } else {
            progress.streakDays = 1
        }
        return nil
    }
}

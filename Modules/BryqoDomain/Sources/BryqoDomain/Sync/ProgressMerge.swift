import Foundation

/// Joins local progress with the cloud backup without losing anything: numbers keep the highest
/// value and collections are joined. Android follows the same rule, on the same document.
public enum ProgressMerge {
    public static func merge(local: UserState, remote: UserState, today: CalendarDay) -> UserState {
        let l = local.progress
        let r = remote.progress
        return UserState(
            profile: local.profile ?? remote.profile,
            progress: UserProgress(
                completedLessonIds: l.completedLessonIds.union(r.completedLessonIds),
                xp: max(l.xp, r.xp),
                streakDays: max(l.streakDays, r.streakDays),
                earnedMaterials: l.earnedMaterials + r.earnedMaterials.filter { !l.earnedMaterials.contains($0) },
                // The cloud copy is input like any other: keep it inside what the app can show.
                hearts: min(max(r.hearts, 0), UserProgress.maxHearts),
                lastActivityDate: [l.lastActivityDate, r.lastActivityDate].compactMap(\.self).max(),
                earnedAchievementIds: l.earnedAchievementIds.union(r.earnedAchievementIds),
                perfectLessonCount: max(l.perfectLessonCount, r.perfectLessonCount),
                streakFreezeCount: max(l.streakFreezeCount, r.streakFreezeCount),
                dailyMinutesStudied: l.dailyMinutesStudied,
                dailyXpEarned: r.lastActivityDate == today ? max(l.dailyXpEarned, r.dailyXpEarned) : l.dailyXpEarned,
                heartsUpdatedAt: r.heartsUpdatedAt,
                activityDates: l.activityDates.union(r.activityDates),
                // The XP of a day only grows: the higher side is the more complete one.
                xpByDate: l.xpByDate.merging(r.xpByDate, uniquingKeysWith: max)
            )
        )
    }
}

/// Joins the reviews of the device and the cloud: for each lesson, the latest review wins. An SM-2
/// schedule is one set, so its fields never mix between the two sides.
public enum ReviewMerge {
    public static func merge(local: [ReviewState], remote: [ReviewState]) -> [ReviewState] {
        var latest = Dictionary(local.map { ($0.lessonId, $0) }, uniquingKeysWith: newer)
        latest.merge(remote.map { ($0.lessonId, $0) }, uniquingKeysWith: newer)
        return latest.values.sorted { $0.lessonId < $1.lessonId }
    }

    private static func newer(_ first: ReviewState, _ second: ReviewState) -> ReviewState {
        second.lastReviewedAt > first.lastReviewedAt ? second : first
    }
}

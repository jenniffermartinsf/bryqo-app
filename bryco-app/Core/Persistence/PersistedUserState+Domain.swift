import BryqoDomain
import Foundation

/// The bridge between the stored row and the domain's values.
extension PersistedUserState {
    var userState: UserState {
        let xp = (try? JSONDecoder().decode([String: Int].self, from: xpByDay)) ?? [:]
        return UserState(
            profile: profile,
            progress: UserProgress(
                completedLessonIds: Set(completedLessonIds),
                xp: self.xp,
                streakDays: streakDays,
                earnedMaterials: earnedMaterials,
                hearts: hearts,
                lastActivityDate: lastActivityDay.flatMap(CalendarDay.init(iso:)),
                earnedAchievementIds: Set(earnedAchievementIds),
                perfectLessonCount: perfectLessonCount,
                streakFreezeCount: streakFreezeCount,
                dailyMinutesStudied: dailyMinutesStudied,
                dailyXpEarned: dailyXpEarned,
                heartsUpdatedAt: heartsUpdatedAt,
                activityDates: Set(activityDays.compactMap(CalendarDay.init(iso:))),
                xpByDate: Dictionary(
                    xp.compactMap { key, value in CalendarDay(iso: key).map { ($0, value) } }, uniquingKeysWith: max
                )
            )
        )
    }

    private var profile: OnboardingProfile? {
        guard let displayName, let experience, let goal else { return nil }
        return OnboardingProfile(
            displayName: displayName, experience: experience, goal: goal,
            dailyGoalMinutes: dailyGoalMinutes, accountCreatedDate: accountCreatedDate
        )
    }

    func apply(_ state: UserState) {
        let progress = state.progress
        completedLessonIds = progress.completedLessonIds.sorted()
        xp = progress.xp
        streakDays = progress.streakDays
        earnedMaterials = progress.earnedMaterials
        hearts = progress.hearts
        heartsUpdatedAt = progress.heartsUpdatedAt
        lastActivityDay = progress.lastActivityDate?.iso
        activityDays = progress.activityDates.sorted().map(\.iso)
        xpByDay = Self.encoded(xpByDate: progress.xpByDate)
        earnedAchievementIds = progress.earnedAchievementIds.sorted()
        perfectLessonCount = progress.perfectLessonCount
        streakFreezeCount = progress.streakFreezeCount
        dailyMinutesStudied = progress.dailyMinutesStudied
        dailyXpEarned = progress.dailyXpEarned

        displayName = state.profile?.displayName
        experience = state.profile?.experience
        goal = state.profile?.goal
        if let profile = state.profile {
            dailyGoalMinutes = profile.dailyGoalMinutes
            accountCreatedDate = profile.accountCreatedDate
        }
    }

    nonisolated static func encoded(xpByDate: [CalendarDay: Int]) -> Data {
        let days = Dictionary(uniqueKeysWithValues: xpByDate.map { ($0.key.iso, $0.value) })
        return (try? JSONEncoder().encode(days)) ?? Data()
    }
}

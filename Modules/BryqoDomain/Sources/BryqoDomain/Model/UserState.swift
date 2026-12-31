import Foundation

/// Everything about the person: the onboarding profile (nothing before it) and the progress.
public struct UserState: Equatable, Sendable {
    public var profile: OnboardingProfile?
    public var progress: UserProgress

    public init(profile: OnboardingProfile? = nil, progress: UserProgress = UserProgress()) {
        self.profile = profile
        self.progress = progress
    }

    public var opensAllUnits: Bool { profile?.opensAllUnits == true }
}

public struct OnboardingProfile: Equatable, Sendable {
    public var displayName: String
    /// An `Experience` raw value. Unknown values follow the path in order.
    public var experience: String
    /// A `LearningGoal` raw value.
    public var goal: String
    public var dailyGoalMinutes: Int
    public var accountCreatedDate: Date

    public init(displayName: String, experience: String, goal: String, dailyGoalMinutes: Int, accountCreatedDate: Date) {
        self.displayName = displayName
        self.experience = experience
        self.goal = goal
        self.dailyGoalMinutes = dailyGoalMinutes
        self.accountCreatedDate = accountCreatedDate
    }

    public var opensAllUnits: Bool { Experience(rawValue: experience)?.opensAllUnits == true }
}

public struct UserProgress: Equatable, Sendable {
    public static let maxHearts = 5

    public var completedLessonIds: Set<String>
    public var xp: Int
    public var streakDays: Int
    public var earnedMaterials: [String]
    public var hearts: Int
    /// Last day with study, in the person's time zone.
    public var lastActivityDate: CalendarDay?
    public var earnedAchievementIds: Set<String>
    public var perfectLessonCount: Int
    /// Streak freezes: each one covers a missed day by itself.
    public var streakFreezeCount: Int
    public var dailyMinutesStudied: Int
    public var dailyXpEarned: Int
    /// Hearts regeneration baseline: moves forward with each heart recovered.
    public var heartsUpdatedAt: Date
    /// Days with study: the history behind the streak.
    public var activityDates: Set<CalendarDay>
    /// XP earned on each day.
    public var xpByDate: [CalendarDay: Int]

    public init(
        completedLessonIds: Set<String> = [],
        xp: Int = 0,
        streakDays: Int = 0,
        earnedMaterials: [String] = [],
        hearts: Int = UserProgress.maxHearts,
        lastActivityDate: CalendarDay? = nil,
        earnedAchievementIds: Set<String> = [],
        perfectLessonCount: Int = 0,
        streakFreezeCount: Int = 1,
        dailyMinutesStudied: Int = 0,
        dailyXpEarned: Int = 0,
        heartsUpdatedAt: Date = Date(timeIntervalSince1970: 0),
        activityDates: Set<CalendarDay> = [],
        xpByDate: [CalendarDay: Int] = [:]
    ) {
        self.completedLessonIds = completedLessonIds
        self.xp = xp
        self.streakDays = streakDays
        self.earnedMaterials = earnedMaterials
        self.hearts = hearts
        self.lastActivityDate = lastActivityDate
        self.earnedAchievementIds = earnedAchievementIds
        self.perfectLessonCount = perfectLessonCount
        self.streakFreezeCount = streakFreezeCount
        self.dailyMinutesStudied = dailyMinutesStudied
        self.dailyXpEarned = dailyXpEarned
        self.heartsUpdatedAt = heartsUpdatedAt
        self.activityDates = activityDates
        self.xpByDate = xpByDate
    }
}

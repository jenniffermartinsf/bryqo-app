import BryqoDomain
import Foundation

/// What the widget knows at a given moment. `notStarted` before the onboarding.
enum WidgetState: Equatable {
    case notStarted
    case progress(WidgetProgress)

    /// The saved progress only turns the day when the app opens. The widget is seen before that,
    /// so it applies the same rules here, without saving anything.
    init(_ snapshot: BryqoWidgetSnapshot?, at date: Date, in timeZone: TimeZone = .current) {
        guard let snapshot, snapshot.hasStarted else {
            self = .notStarted
            return
        }
        let today = CalendarDay(date, in: timeZone)
        let progress = GamificationRules.applyStreakDecay(
            UserProgress(
                streakDays: snapshot.streakDays, lastActivityDate: snapshot.lastActivityDate,
                streakFreezeCount: snapshot.streakFreezeCount
            ),
            today: today
        )
        self = .progress(WidgetProgress(
            streakDays: progress.streakDays,
            isStreakAtRisk: GamificationRules.isStreakAtRisk(progress, today: today),
            dailyXp: snapshot.xpDay == today ? snapshot.dailyXp : 0,
            goalXp: snapshot.goalXp,
            dueReviews: snapshot.reviewDates.count { $0 <= date }
        ))
    }
}

struct WidgetProgress: Equatable {
    var streakDays: Int
    /// A living streak not kept today yet.
    var isStreakAtRisk: Bool
    var dailyXp: Int
    var goalXp: Int
    var dueReviews: Int

    var hasReachedGoal: Bool { dailyXp >= goalXp }

    var goalFraction: Double {
        goalXp > 0 ? min(1, max(0, Double(dailyXp) / Double(goalXp))) : 1
    }
}

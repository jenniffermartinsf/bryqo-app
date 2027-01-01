import Foundation

/// When the daily reminder is worth it: at 19h, and only with a streak to lose.
public enum DailyReminder {
    public static let hour = 19
    /// After this many days without study, the reminder goes quiet until the person comes back.
    public static let maxNotices = 3

    public struct Notice: Equatable, Sendable {
        public let date: Date
        /// The streak that day's lesson would keep.
        public let streakDays: Int
    }

    /// The next reminders if nobody studies from now on. iOS runs no code at 19h, so the whole
    /// answer is scheduled ahead, and made again whenever the progress changes.
    public static func notices(for progress: UserProgress, now: Date, in timeZone: TimeZone) -> [Notice] {
        let today = CalendarDay(now, in: timeZone)
        let notices: [Notice] = (0...maxNotices).compactMap { offset in
            let day = today.adding(days: offset)
            let date = day.date(atHour: hour, in: timeZone)
            let progress = GamificationRules.applyStreakDecay(progress, today: day)
            guard date > now, GamificationRules.isStreakAtRisk(progress, today: day) else { return nil }
            return Notice(date: date, streakDays: progress.streakDays)
        }
        return Array(notices.prefix(maxNotices))
    }
}

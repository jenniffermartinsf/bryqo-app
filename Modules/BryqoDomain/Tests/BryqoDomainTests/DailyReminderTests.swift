import Foundation
import Testing
@testable import BryqoDomain

@Suite("Daily reminder")
struct DailyReminderTests {
    private func dates(_ progress: UserProgress, _ now: Date) -> [Date] {
        DailyReminder.notices(for: progress, now: now, in: saoPaulo).map(\.date)
    }

    private func progress(last: String, freezes: Int = 0) -> UserProgress {
        UserProgress(streakDays: 3, lastActivityDate: day(last), streakFreezeCount: freezes)
    }

    @Test("Before 19h a streak not kept yet is reminded today")
    func today() {
        #expect(dates(progress(last: "2026-12-12"), at("2026-12-13", 14, 30)) == [at("2026-12-13", 19)])
    }

    @Test("At 19h today's reminder is over and, with no freeze, tomorrow there is nothing to save")
    func afterTheHour() {
        #expect(dates(progress(last: "2026-12-12"), at("2026-12-13", 19)).isEmpty)
    }

    @Test("After studying, it waits for tomorrow, across the end of the month and the year")
    func studiedToday() {
        #expect(dates(progress(last: "2026-12-31"), at("2026-12-31", 21)) == [at("2027-01-01", 19)])
    }

    @Test("A streak freeze keeps the streak, and the reminder, for a few more days")
    func freeze() {
        let dates = dates(progress(last: "2026-12-13", freezes: 1), at("2026-12-13", 20))
        #expect(dates == [at("2026-12-14", 19), at("2026-12-15", 19), at("2026-12-16", 19)])
    }

    @Test("No streak, or one already lost, is not worth a notification")
    func nothingToLose() {
        #expect(dates(UserProgress(), at("2026-12-13", 9)).isEmpty)
        #expect(dates(progress(last: "2026-12-10"), at("2026-12-13", 9)).isEmpty)
    }
}

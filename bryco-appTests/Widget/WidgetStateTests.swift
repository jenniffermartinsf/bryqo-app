import BryqoDomain
import Foundation
import Testing
@testable import bryco_app

@MainActor
@Suite("Widget state")
struct WidgetStateTests {
    private let zone = TimeZone(identifier: "America/Sao_Paulo")!
    private let today = CalendarDay(iso: "2026-12-15")!
    private var now: Date { today.date(atHour: 9, in: zone) }

    private func progress(
        streak: Int, last: CalendarDay, freezes: Int = 0, xp: Int = 0, xpDay: CalendarDay? = nil, reviews: [Date] = []
    ) -> WidgetProgress? {
        let snapshot = BryqoWidgetSnapshot(
            hasStarted: true, streakDays: streak, streakFreezeCount: freezes, lastActivityDate: last,
            dailyXp: xp, xpDay: xpDay ?? last, goalXp: 30, reviewDates: reviews
        )
        guard case .progress(let progress) = WidgetState(snapshot, at: now, in: zone) else { return nil }
        return progress
    }

    @Test("Studied today keeps the streak safe and counts toward the goal")
    func studiedToday() {
        #expect(progress(streak: 3, last: today, xp: 20) == WidgetProgress(
            streakDays: 3, isStreakAtRisk: false, dailyXp: 20, goalXp: 30, dueReviews: 0
        ))
    }

    @Test("A new day resets the goal and puts the streak at risk before the app opens")
    func newDay() {
        #expect(progress(streak: 3, last: today.adding(days: -1), xp: 40) == WidgetProgress(
            streakDays: 3, isStreakAtRisk: true, dailyXp: 0, goalXp: 30, dueReviews: 0
        ))
    }

    @Test("A missed day loses the streak, unless a freeze covers it")
    func missedDay() {
        #expect(progress(streak: 5, last: today.adding(days: -3))?.streakDays == 0)
        #expect(progress(streak: 5, last: today.adding(days: -3), freezes: 1)?.streakDays == 5)
    }

    @Test("Only reviews already due are counted, at the time the widget shows")
    func reviews() {
        let dates = [now.addingTimeInterval(-60), now, now.addingTimeInterval(3600)]
        #expect(progress(streak: 1, last: today, reviews: dates)?.dueReviews == 2)
    }

    @Test("Before the onboarding, or with nothing saved, there is no progress")
    func notStarted() {
        let snapshot = BryqoAppState(inMemory: true).widgetSnapshot
        #expect(!snapshot.hasStarted)
        #expect(WidgetState(snapshot, at: now, in: zone) == .notStarted)
        #expect(WidgetState(nil, at: now, in: zone) == .notStarted)
    }

    @Test("The app leaves the streak, the XP and the review dates for the widget")
    func snapshotOfTheApp() throws {
        let appState = BryqoAppState(inMemory: true)
        appState.completeOnboarding(
            displayName: "Jenni", experience: .neverCoded, goal: .solidFoundation, dailyGoal: .regular
        )
        let lesson = try #require(appState.content.units.first?.lessons.first)
        appState.completeLesson(lesson)

        let snapshot = appState.widgetSnapshot

        #expect(snapshot.hasStarted)
        #expect(snapshot.streakDays == 1)
        #expect(snapshot.dailyXp == lesson.xpReward)
        #expect(snapshot.xpDay == appState.today)
        #expect(snapshot.reviewDates.count == 1)
    }
}

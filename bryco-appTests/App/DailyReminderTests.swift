import BryqoDomain
import Foundation
import Testing
import UserNotifications
@testable import bryco_app

/// Stands in for `UNUserNotificationCenter`: keeps scheduled requests in memory and grants or
/// denies permission on demand.
@MainActor
final class FakeNotificationCenter: NotificationScheduling {
    var grantsPermission = true
    private(set) var pending: [UNNotificationRequest] = []
    private(set) var permissionRequests = 0

    func requestAuthorization(options: UNAuthorizationOptions) async throws -> Bool {
        permissionRequests += 1
        return grantsPermission
    }

    func schedule(_ request: UNNotificationRequest) {
        pending.removeAll { $0.identifier == request.identifier }
        pending.append(request)
    }

    func removePendingNotificationRequests(withIdentifiers identifiers: [String]) {
        pending.removeAll { identifiers.contains($0.identifier) }
    }
}

@MainActor
@Suite("Daily reminder")
struct DailyReminderTests {
    let center = FakeNotificationCenter()
    let clock = TestClock()
    private let lesson = BryqoContent.logicaUnit.lessons[0]

    private func appState() -> BryqoAppState {
        BryqoAppState(
            inMemory: true,
            notificationManager: BryqoNotificationManager(center: center, now: { clock.now }), now: { clock.now }
        )
    }

    /// Days from today each pending reminder fires, all at 19h.
    private var offsets: [Int] {
        center.pending.compactMap { request in
            guard let trigger = request.trigger as? UNCalendarNotificationTrigger, !trigger.repeats,
                  trigger.dateComponents.hour == 19,
                  let date = Calendar(identifier: .gregorian).date(from: trigger.dateComponents) else { return nil }
            let calendar = Calendar.current
            return calendar.dateComponents(
                [.day], from: calendar.startOfDay(for: clock.now), to: calendar.startOfDay(for: date)
            ).day
        }
    }

    @Test("Without a streak there is nothing to remind of")
    func noStreak() async {
        let appState = appState()
        appState.notificationsEnabled = true

        await appState.scheduleReminderIfAllowed()

        #expect(appState.notificationsEnabled)
        #expect(center.pending.isEmpty)
    }

    @Test("Studying schedules from tomorrow on, without piling up")
    func studyingMovesReminder() {
        let appState = appState()
        appState.notificationsEnabled = true

        appState.completeLesson(lesson)
        appState.completeTraining(correctCount: 1)

        #expect(offsets == [1, 2, 3], "The streak freeze still covers the missed days")
        #expect(center.pending.first?.content.title == "Sua sequência está em risco")
        #expect(center.pending.first?.content.body == "Um treino rápido hoje mantém seu 1 dia de sequência.")
    }

    @Test("The reminder that repeated every day in older versions goes away")
    func legacyReminder() {
        center.schedule(UNNotificationRequest(
            identifier: BryqoNotificationManager.legacyReminderID, content: UNNotificationContent(), trigger: nil
        ))
        let appState = appState()
        appState.notificationsEnabled = true

        appState.appBecameActive()

        #expect(center.pending.isEmpty)
    }

    @Test("If permission is denied, the switch goes back off and nothing is scheduled")
    func deniedPermissionTurnsSwitchOff() async {
        center.grantsPermission = false
        let appState = appState()
        appState.completeLesson(lesson)
        appState.notificationsEnabled = true

        await appState.scheduleReminderIfAllowed()

        #expect(!appState.notificationsEnabled)
        #expect(center.permissionRequests == 1)
        #expect(center.pending.isEmpty)
        #expect(appState.isReminderBlocked, "The profile says how to allow it")
    }

    @Test("Turning the reminder off cancels it")
    func disableCancels() {
        let appState = appState()
        appState.notificationsEnabled = true
        appState.completeLesson(lesson)
        #expect(!center.pending.isEmpty)

        appState.setNotificationsEnabled(false)

        #expect(center.pending.isEmpty)
    }

    @Test("It is offered once, after there is a streak to keep")
    func offer() {
        let appState = appState()
        #expect(!appState.shouldOfferReminder)

        appState.completeLesson(lesson)
        #expect(appState.shouldOfferReminder)

        appState.reminderWasOffered()
        #expect(!appState.shouldOfferReminder)
    }

    @Test("Whoever already has the reminder isn't asked")
    func noOfferWhenOn() {
        let appState = appState()
        appState.notificationsEnabled = true
        appState.completeLesson(lesson)
        #expect(!appState.shouldOfferReminder)
    }
}

import BryqoDomain
import Foundation
import UserNotifications

/// The part of the notification center the daily reminder uses. `UNUserNotificationCenter`
/// in the app, a recording fake in tests.
protocol NotificationScheduling: AnyObject {
    func requestAuthorization(options: UNAuthorizationOptions) async throws -> Bool
    func schedule(_ request: UNNotificationRequest)
    func removePendingNotificationRequests(withIdentifiers identifiers: [String])
}

extension UNUserNotificationCenter: NotificationScheduling {
    func schedule(_ request: UNNotificationRequest) {
        add(request, withCompletionHandler: nil)
    }
}

/// Schedules the reminders `DailyReminder` asks for.
final class BryqoNotificationManager {
    nonisolated static let reminderIDs = (0..<DailyReminder.maxNotices).map { "bryqo.daily.reminder.\($0)" }
    /// Repeated every day, streak or not, in versions before the store.
    nonisolated static let legacyReminderID = "bryqo.daily.reminder"

    private let center: NotificationScheduling
    private let timeZone: TimeZone
    private let now: () -> Date

    init(
        center: NotificationScheduling = UNUserNotificationCenter.current(),
        timeZone: TimeZone = .current,
        now: @escaping () -> Date = Date.init
    ) {
        self.center = center
        self.timeZone = timeZone
        self.now = now
    }

    func requestPermission() async -> Bool {
        (try? await center.requestAuthorization(options: [.alert, .sound])) ?? false
    }

    func cancel() {
        center.removePendingNotificationRequests(withIdentifiers: Self.reminderIDs + [Self.legacyReminderID])
    }

    /// Replaces every pending reminder with the ones this progress deserves.
    func reschedule(for progress: UserProgress) {
        cancel()
        var calendar = Calendar(identifier: .gregorian)
        calendar.timeZone = timeZone
        for (id, notice) in zip(Self.reminderIDs, DailyReminder.notices(for: progress, now: now(), in: timeZone)) {
            let moment = calendar.dateComponents([.year, .month, .day, .hour, .minute], from: notice.date)
            center.schedule(UNNotificationRequest(
                identifier: id, content: content(streakDays: notice.streakDays),
                trigger: UNCalendarNotificationTrigger(dateMatching: moment, repeats: false)
            ))
        }
    }

    private func content(streakDays: Int) -> UNNotificationContent {
        let content = UNMutableNotificationContent()
        content.title = "Sua sequência está em risco"
        content.body = streakDays == 1
            ? "Um treino rápido hoje mantém seu 1 dia de sequência."
            : "Um treino rápido hoje mantém seus \(streakDays) dias de sequência."
        content.sound = .default
        return content
    }
}

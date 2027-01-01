import UserNotifications

/// Tapping the reminder opens the lessons, like the widget does.
final class ReminderTapHandler: NSObject, UNUserNotificationCenterDelegate {
    private let onTap: @MainActor () -> Void

    init(onTap: @escaping @MainActor () -> Void) {
        self.onTap = onTap
    }

    nonisolated func userNotificationCenter(
        _ center: UNUserNotificationCenter, didReceive response: UNNotificationResponse
    ) async {
        guard response.actionIdentifier == UNNotificationDefaultActionIdentifier else { return }
        await onTap()
    }
}

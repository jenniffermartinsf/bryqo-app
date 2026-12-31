import UserNotifications

/// A notification center that schedules nothing: the default for in-memory app states.
final class NoNotifications: NotificationScheduling {
    func requestAuthorization(options: UNAuthorizationOptions) async throws -> Bool { false }
    func schedule(_ request: UNNotificationRequest) {}
    func removePendingNotificationRequests(withIdentifiers identifiers: [String]) {}
    func pendingNotificationRequests() async -> [UNNotificationRequest] { [] }
}

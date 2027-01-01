import BryqoDomain
import Foundation

/// What the app leaves for the widget. The widget never opens SwiftData or Firestore.
///
/// **This file must belong to BOTH targets** (app + widget). It holds facts, not what to show:
/// the widget applies the turn of the day by itself, because it is seen before the app opens.
struct BryqoWidgetSnapshot: Codable, Equatable {
    var hasStarted: Bool
    var streakDays: Int
    var streakFreezeCount: Int
    var lastActivityDate: CalendarDay?
    /// XP earned on `xpDay`; on any other day it is zero.
    var dailyXp: Int
    var xpDay: CalendarDay
    var goalXp: Int
    /// When each scheduled review falls due.
    var reviewDates: [Date]
}

/// Reads/writes the widget snapshot in the shared App Group container.
enum BryqoSharedStore {
    /// Must match the App Group configured in both targets' entitlements.
    static let appGroupId = "group.com.jenniffermartinsf.bryqo"
    static let snapshotKey = "bryqo.widget.snapshot"

    private static var defaults: UserDefaults? { UserDefaults(suiteName: appGroupId) }

    /// `false` when the widget already has exactly this: a redraw would be wasted.
    static func write(_ snapshot: BryqoWidgetSnapshot) -> Bool {
        guard let defaults, snapshot != read(), let data = try? JSONEncoder().encode(snapshot) else { return false }
        defaults.set(data, forKey: snapshotKey)
        return true
    }

    static func read() -> BryqoWidgetSnapshot? {
        guard let defaults, let data = defaults.data(forKey: snapshotKey) else { return nil }
        return try? JSONDecoder().decode(BryqoWidgetSnapshot.self, from: data)
    }
}

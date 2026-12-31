import Foundation

/// A day on the calendar, with no time and no time zone: what "studied today" really means.
///
/// Always Gregorian, whatever calendar the device uses, because the cloud stores ISO days
/// (`2026-12-14`) that the Android app also reads.
public struct CalendarDay: Hashable, Comparable, Codable, Sendable {
    public let year: Int
    public let month: Int
    public let day: Int

    /// `nil` when the date doesn't exist, like February 30.
    public init?(year: Int, month: Int, day: Int) {
        guard (1...9999).contains(year), (1...12).contains(month),
              day >= 1, day <= Self.length(ofMonth: month, year: year) else { return nil }
        self.init(uncheckedYear: year, month: month, day: day)
    }

    /// The day `date` falls on for someone in `timeZone`.
    public init(_ date: Date, in timeZone: TimeZone) {
        let parts = Self.gregorian(timeZone).dateComponents([.year, .month, .day], from: date)
        self.init(uncheckedYear: parts.year!, month: parts.month!, day: parts.day!)
    }

    /// Reads `2026-12-14`.
    public init?(iso: String) {
        let parts = iso.split(separator: "-", omittingEmptySubsequences: false)
        guard parts.map(\.count) == [4, 2, 2],
              parts.allSatisfy({ $0.allSatisfy { $0.isASCII && $0.isNumber } }) else { return nil }
        self.init(year: Int(parts[0])!, month: Int(parts[1])!, day: Int(parts[2])!)
    }

    private init(uncheckedYear year: Int, month: Int, day: Int) {
        self.year = year
        self.month = month
        self.day = day
    }

    public var iso: String {
        "\(Self.padded(year, 4))-\(Self.padded(month, 2))-\(Self.padded(day, 2))"
    }

    /// The moment `hour` o'clock happens on this day in `timeZone`.
    public func date(atHour hour: Int = 0, in timeZone: TimeZone) -> Date {
        Self.gregorian(timeZone).date(from: DateComponents(year: year, month: month, day: day, hour: hour))!
    }

    public func adding(days: Int) -> CalendarDay {
        let utc = TimeZone.gmt
        let moved = Self.gregorian(utc).date(byAdding: .day, value: days, to: date(atHour: 12, in: utc))!
        return CalendarDay(moved, in: utc)
    }

    /// The same day in another year; February 29 becomes the 28th when that year has no 29th.
    public func adding(years: Int) -> CalendarDay {
        let target = year + years
        return CalendarDay(
            uncheckedYear: target, month: month, day: min(day, Self.length(ofMonth: month, year: target))
        )
    }

    public static func < (left: CalendarDay, right: CalendarDay) -> Bool {
        (left.year, left.month, left.day) < (right.year, right.month, right.day)
    }

    private static func gregorian(_ timeZone: TimeZone) -> Calendar {
        var calendar = Calendar(identifier: .gregorian)
        calendar.timeZone = timeZone
        return calendar
    }

    private static func length(ofMonth month: Int, year: Int) -> Int {
        switch month {
        case 2: year % 4 == 0 && (year % 100 != 0 || year % 400 == 0) ? 29 : 28
        case 4, 6, 9, 11: 30
        default: 31
        }
    }

    private static func padded(_ value: Int, _ width: Int) -> String {
        let text = String(value)
        return String(repeating: "0", count: max(0, width - text.count)) + text
    }
}

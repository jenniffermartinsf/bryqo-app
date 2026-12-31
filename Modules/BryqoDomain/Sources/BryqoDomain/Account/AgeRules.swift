/// The answer to the age question. The birth date itself is never stored.
public enum AgeCheck: String, Sendable { case pending, adult, underage }

/// Bryqo is for adults only.
public enum AgeRules {
    public static let minimumAge = 18
    public static let dateDigits = 8
    private static let maximumAge = 120

    public static func isAdult(birthDate: CalendarDay, today: CalendarDay) -> Bool {
        birthDate.adding(years: minimumAge) <= today
    }

    /// Reads "03052001" as May 3, 2001. `nil` if the date doesn't exist or can't be a birth date.
    public static func parseBirthDate(_ digits: String, today: CalendarDay) -> CalendarDay? {
        guard digits.count == dateDigits, digits.allSatisfy({ $0.isASCII && $0.isNumber }),
              let day = Int(digits.prefix(2)), let month = Int(digits.dropFirst(2).prefix(2)),
              let year = Int(digits.suffix(4)),
              let date = CalendarDay(year: year, month: month, day: day) else { return nil }
        return date <= today && date > today.adding(years: -maximumAge) ? date : nil
    }
}

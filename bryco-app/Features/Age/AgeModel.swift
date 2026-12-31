import BryqoDomain
import Foundation
import Observation

/// Asks for the birth date and keeps only the answer: an adult or not.
@Observable
final class AgeModel {
    /// What was typed: only digits, eight at most. The slashes are drawn over it, because a field that
    /// rewrites itself loses digits from whoever types fast.
    var digits = "" {
        didSet {
            let allowed = String(digits.filter { $0.isASCII && $0.isNumber }.prefix(AgeRules.dateDigits))
            if allowed != digits { digits = allowed }
            if digits != oldValue { isInvalid = false }
        }
    }
    private(set) var isInvalid = false
    /// Counts wrong dates, so the shake also plays when the same one is sent twice.
    private(set) var failureCount = 0
    /// The date to check again before the app closes itself to this person.
    private(set) var confirming: CalendarDay?

    @ObservationIgnored private let today: () -> CalendarDay
    @ObservationIgnored private let onAnswer: (AgeCheck) -> Void

    init(today: @escaping () -> CalendarDay, onAnswer: @escaping (AgeCheck) -> Void) {
        self.today = today
        self.onAnswer = onAnswer
    }

    var isComplete: Bool { digits.count == AgeRules.dateDigits }

    func submit() {
        guard isComplete else { return }
        guard let birthDate = AgeRules.parseBirthDate(digits, today: today()) else {
            isInvalid = true
            failureCount += 1
            return
        }
        if AgeRules.isAdult(birthDate: birthDate, today: today()) {
            answer(.adult)
        } else {
            // One wrong digit in the year would close the app to an adult.
            confirming = birthDate
        }
    }

    func fixDate() { confirming = nil }

    func confirmDate() {
        if confirming != nil { answer(.underage) }
    }

    private func answer(_ check: AgeCheck) {
        digits = ""
        confirming = nil
        onAnswer(check)
    }

    /// The part of the date already typed, with its slashes.
    var typedDate: String { String(maskedDate.prefix(typedLength)) }
    /// What is still missing, in the shape of the date: "aa" when only the last two digits are.
    var missingDate: String { String(maskedDate.dropFirst(typedLength)) }

    private var typedLength: Int { digits.count + (digits.count > 4 ? 2 : digits.count > 2 ? 1 : 0) }

    private var maskedDate: String {
        var date = Array("ddmmaaaa")
        for (index, digit) in digits.enumerated() { date[index] = digit }
        return "\(String(date[0..<2]))/\(String(date[2..<4]))/\(String(date[4...]))"
    }
}

extension CalendarDay {
    /// "3 de maio de 2010"; the first of the month is "1º".
    var fullText: String {
        var calendar = Calendar(identifier: .gregorian)
        calendar.locale = Locale(identifier: "pt_BR")
        return "\(day == 1 ? "1º" : "\(day)") de \(calendar.monthSymbols[month - 1]) de \(year)"
    }
}

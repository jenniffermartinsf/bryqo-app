import Testing
@testable import BryqoDomain

@Suite("Age rules")
struct AgeRulesTests {
    private let today = day("2026-12-22")

    @Test("Who turns 18 today is already an adult; tomorrow is not")
    func adulthood() {
        #expect(AgeRules.isAdult(birthDate: day("2008-12-22"), today: today))
        #expect(!AgeRules.isAdult(birthDate: day("2008-12-23"), today: today))
    }

    @Test("Day, month and year are read in the Brazilian order")
    func parsing() {
        #expect(AgeRules.parseBirthDate("03052001", today: today) == day("2001-05-03"))
        #expect(AgeRules.parseBirthDate("29022004", today: today) == day("2004-02-29"))
    }

    @Test("Dates that don't exist or can't be a birth are refused", arguments: [
        "", "0305200", "31022001", "29022005", "00012001", "01132001", "23122026", "01011800", "aa052001",
    ])
    func refused(digits: String) {
        #expect(AgeRules.parseBirthDate(digits, today: today) == nil)
    }
}

@Suite("Account rules")
struct AccountRulesTests {
    @Test("Accepts a common e-mail, ignoring spaces around it", arguments: [
        "jenni@bryqo.app", "  jenni.martins+vale@mail.com.br ",
    ])
    func validEmail(email: String) {
        #expect(AccountRules.isValidEmail(email))
    }

    @Test("Rejects e-mails without user, domain or dot", arguments: [
        "", "jenni", "jenni@", "@bryqo.app", "jenni@bryqo", "jen ni@bryqo.app",
    ])
    func invalidEmail(email: String) {
        #expect(!AccountRules.isValidEmail(email))
    }

    @Test("A password needs at least eight characters")
    func password() {
        #expect(!AccountRules.isValidPassword("1234567"))
        #expect(AccountRules.isValidPassword("12345678"))
    }
}

import Testing
@testable import bryco_app

@MainActor
@Suite("E-mail form")
struct EmailFormTests {
    @Test("E-mails", arguments: [
        ("ana@exemplo.com", true), ("  ana@exemplo.com ", true),
        ("", false), ("ana", false), ("ana@exemplo", false), ("a na@exemplo.com", false)
    ])
    func email(value: String, isValid: Bool) {
        let form = EmailForm(mode: .signIn, email: value)
        #expect((form.emailError == nil) == isValid)
    }

    @Test("The minimum length applies only to new passwords")
    func passwordLength() {
        #expect(EmailForm(mode: .create, password: "1234567").passwordError != nil)
        #expect(EmailForm(mode: .create, password: "12345678").passwordError == nil)
        #expect(EmailForm(mode: .signIn, password: "123456").passwordError == nil)
        #expect(EmailForm(mode: .signIn).passwordError != nil)
    }
}

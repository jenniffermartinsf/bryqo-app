import BryqoDomain
import Foundation

/// The e-mail and password being typed, and what's wrong with them.
struct EmailForm: Equatable {
    enum Mode { case create, signIn }

    static let minimumPasswordLength = AccountRules.minimumPasswordLength

    var mode: Mode
    var email = ""
    var password = ""

    var trimmedEmail: String { email.trimmingCharacters(in: .whitespacesAndNewlines) }

    var emailError: String? {
        if trimmedEmail.isEmpty { return "Digite seu e-mail." }
        return AccountRules.isValidEmail(email) ? nil : "Esse e-mail não parece certo."
    }

    /// The minimum length only applies to new passwords: an older account may have a shorter one.
    var passwordError: String? {
        if password.isEmpty { return "Digite sua senha." }
        if mode == .create, !AccountRules.isValidPassword(password) {
            return "A senha precisa de pelo menos \(Self.minimumPasswordLength) caracteres."
        }
        return nil
    }

    var isValid: Bool { emailError == nil && passwordError == nil }
}

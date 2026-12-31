import Foundation

/// The e-mail and password being typed, and what's wrong with them.
struct EmailForm: Equatable {
    enum Mode { case create, signIn }

    static let minimumPasswordLength = 8

    var mode: Mode
    var email = ""
    var password = ""

    var trimmedEmail: String { email.trimmingCharacters(in: .whitespacesAndNewlines) }

    var emailError: String? {
        if trimmedEmail.isEmpty { return "Digite seu e-mail." }
        let pattern = /[^@\s]+@[^@\s]+\.[^@\s]+/
        return trimmedEmail.wholeMatch(of: pattern) == nil ? "Esse e-mail não parece certo." : nil
    }

    /// The minimum length only applies to new passwords: an older account may have a shorter one.
    var passwordError: String? {
        if password.isEmpty { return "Digite sua senha." }
        if mode == .create, password.count < Self.minimumPasswordLength {
            return "A senha precisa de pelo menos \(Self.minimumPasswordLength) caracteres."
        }
        return nil
    }

    var isValid: Bool { emailError == nil && passwordError == nil }
}

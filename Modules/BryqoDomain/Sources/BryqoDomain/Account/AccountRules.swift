import Foundation

/// Local rules for the account forms: warn before going to the cloud and coming back with an error.
public enum AccountRules {
    public static let minimumPasswordLength = 8

    /// Something before and after the @, and a dot in the domain. The real check is the e-mail arriving.
    public static func isValidEmail(_ email: String) -> Bool {
        email.trimmingCharacters(in: .whitespacesAndNewlines)
            .wholeMatch(of: /[^\s@]+@[^\s@]+\.[^\s@]+/) != nil
    }

    public static func isValidPassword(_ password: String) -> Bool {
        password.count >= minimumPasswordLength
    }
}

import FirebaseAuth
import Foundation
@testable import bryco_app

/// Stands in for Firebase.
final class FakeAccount: ProfileAccount {
    var email: String?
    var isEmailVerified = false
    var linkedProviderName: String?
    var signInMethod: SignInMethod? = .email
    var loginData: LoginData?

    var signOutFailure: (any Error)?
    private(set) var signOuts = 0
    var verificationFailure: (any Error)?
    private(set) var verificationsSent = 0
    var identityFailure: (any Error)?
    private(set) var passwords: [String] = []
    var deletionFailure: (any Error)?
    private(set) var deletions = 0

    func refresh() async {}

    func signOut() throws {
        if let signOutFailure { throw signOutFailure }
        signOuts += 1
    }

    func sendEmailVerification() async throws {
        if let verificationFailure { throw verificationFailure }
        verificationsSent += 1
    }

    func confirmIdentity(password: String) async throws {
        passwords.append(password)
        if let identityFailure { throw identityFailure }
    }

    func deleteLogin() async throws {
        if let deletionFailure { throw deletionFailure }
        deletions += 1
    }
}

func authError(_ code: AuthErrorCode) -> NSError {
    NSError(domain: AuthErrorDomain, code: code.rawValue)
}

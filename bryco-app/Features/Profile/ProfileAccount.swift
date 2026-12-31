import Foundation

/// What the Profile screen needs from the account: Firebase in the app, a fake in tests.
protocol ProfileAccount: AnyObject {
    /// `nil` when the provider didn't share it.
    var email: String? { get }
    var isEmailVerified: Bool { get }
    var linkedProviderName: String? { get }
    /// How the person proves who they are before deleting the account; `nil` while signed out.
    var signInMethod: SignInMethod? { get }
    var loginData: LoginData? { get }
    /// Asks the server whether the e-mail was confirmed since the last time.
    func refresh() async
    func sendEmailVerification() async throws
    func signOut() throws
    /// Signs in once more, the same way as always. The password only matters for e-mail accounts.
    func confirmIdentity(password: String) async throws
    /// Only the login: the backup has to go before it. Needs a recent `confirmIdentity`.
    func deleteLogin() async throws
}

/// What the login keeps about the person, for the copy of their data.
nonisolated struct LoginData: Equatable, Sendable {
    let uid: String
    let email: String?
    let name: String?
    let photoURL: URL?
    let createdAt: Date?
    let lastSignInAt: Date?
}

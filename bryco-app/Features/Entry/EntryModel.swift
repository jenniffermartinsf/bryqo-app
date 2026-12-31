import Foundation
import Observation

/// Sign-in behaviour shared by the entry screen and the e-mail screen.
@Observable
final class EntryModel {
    enum Attempt: Equatable {
        case idle
        case signingIn(SignInMethod)
        case failed(String)
    }

    private(set) var attempt: Attempt = .idle
    /// Counts failures, so haptics and the shake also play when the same error repeats.
    private(set) var failureCount = 0
    /// How this device last signed in; drives the "Último usado" badge. Never leaves the device.
    private(set) var lastUsed: SignInMethod?

    @ObservationIgnored private let account: any EntryAccount
    @ObservationIgnored private let displayName: String?
    @ObservationIgnored private let defaults: UserDefaults
    @ObservationIgnored private let syncWithCloud: () async -> Void
    @ObservationIgnored private let onSignedIn: () -> Void

    private static let lastUsedKey = "bryqo.entry.lastUsed"

    /// - Parameters:
    ///   - displayName: the name given in the onboarding, saved on accounts created by e-mail.
    ///   - onSignedIn: called once the account's backup has been reconciled.
    init(
        account: any EntryAccount,
        displayName: String? = nil,
        defaults: UserDefaults = .standard,
        syncWithCloud: @escaping () async -> Void,
        onSignedIn: @escaping () -> Void = {}
    ) {
        self.account = account
        self.displayName = displayName
        self.defaults = defaults
        self.syncWithCloud = syncWithCloud
        self.onSignedIn = onSignedIn
        lastUsed = defaults.string(forKey: Self.lastUsedKey).flatMap(SignInMethod.init)
    }

    var isBusy: Bool {
        if case .signingIn = attempt { true } else { false }
    }

    var errorMessage: String? {
        if case .failed(let message) = attempt { message } else { nil }
    }

    func continueWithGoogle() async {
        await signIn(.google) { try await account.signIn(with: .google) }
    }

    func continueWithApple() async {
        await signIn(.apple) { try await account.signIn(with: .apple) }
    }

    func signIn(email: String, password: String) async {
        await signIn(.email) { try await account.signIn(email: email, password: password) }
    }

    func createAccount(email: String, password: String) async {
        await signIn(.email) {
            try await account.createAccount(name: displayName, email: email, password: password)
        }
    }

    /// Returns whether the request went out. Says the same thing whether or not the e-mail has
    /// an account.
    func sendPasswordReset(to email: String) async -> Bool {
        guard !isBusy else { return false }
        do {
            try await account.sendPasswordReset(to: email)
            attempt = .idle
            return true
        } catch {
            fail(with: error, method: .email)
            return false
        }
    }

    func dismissError() {
        if errorMessage != nil { attempt = .idle }
    }

    /// Ignores taps while an attempt is running, so a double tap never signs in twice.
    private func signIn(_ method: SignInMethod, using signIn: () async throws -> Void) async {
        guard !isBusy else { return }
        attempt = .signingIn(method)
        do {
            try await signIn()
        } catch {
            fail(with: error, method: method)
            return
        }
        lastUsed = method
        defaults.set(method.rawValue, forKey: Self.lastUsedKey)
        await syncWithCloud()
        attempt = .idle
        onSignedIn()
    }

    private func fail(with error: Error, method: SignInMethod) {
        guard let message = SignInFailure.message(for: error, method: method) else {
            attempt = .idle
            return
        }
        attempt = .failed(message)
        failureCount += 1
    }
}

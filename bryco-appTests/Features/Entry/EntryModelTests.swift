import AuthenticationServices
import FirebaseAuth
import Foundation
import GoogleSignIn
import Testing
@testable import bryco_app

private final class FakeEntryAccount: EntryAccount {
    var failure: Error?
    var gate: (() async -> Void)?
    private(set) var calls: [String] = []

    private func record(_ call: String) async throws {
        calls.append(call)
        await gate?()
        if let failure { throw failure }
    }

    func signIn(with provider: AccountProvider) async throws { try await record("\(provider)") }
    func signIn(email: String, password: String) async throws { try await record("signIn \(email)") }
    func createAccount(name: String?, email: String, password: String) async throws {
        try await record("create \(name ?? "-") \(email)")
    }
    func sendPasswordReset(to email: String) async throws { try await record("reset \(email)") }
}

@MainActor
@Suite("Entry")
struct EntryModelTests {
    private let account = FakeEntryAccount()
    private let defaults = UserDefaults(suiteName: "bryqo-tests-\(UUID().uuidString)")!

    private func makeModel(name: String? = nil, onEvent: @escaping (String) -> Void = { _ in }) -> EntryModel {
        EntryModel(
            account: account, displayName: name, defaults: defaults,
            syncWithCloud: { onEvent("sync") }, onSignedIn: { onEvent("signedIn") }
        )
    }

    private func firebaseError(_ code: AuthErrorCode) -> NSError {
        NSError(domain: AuthErrorDomain, code: code.rawValue)
    }

    @Test("Signing in restores the backup before leaving the screen")
    func signInSyncsFirst() async {
        var events: [String] = []
        let model = makeModel { events.append($0) }

        await model.continueWithGoogle()

        #expect(account.calls == ["google"])
        #expect(events == ["sync", "signedIn"])
        #expect(model.attempt == .idle)
    }

    @Test("The last method used is remembered on the device")
    func remembersLastUsed() async {
        #expect(makeModel().lastUsed == nil)
        await makeModel().continueWithApple()
        #expect(makeModel().lastUsed == .apple)
    }

    @Test("A failure shows a message, doesn't sync and isn't remembered")
    func failure() async {
        account.failure = firebaseError(.networkError)
        var events: [String] = []
        let model = makeModel { events.append($0) }

        await model.continueWithGoogle()

        #expect(model.errorMessage == "Sem conexão. Confira a internet e tente de novo.")
        #expect(model.failureCount == 1)
        #expect(model.lastUsed == nil)
        #expect(events.isEmpty)
    }

    @Test("Closing the Apple sheet isn't an error")
    func cancel() async {
        account.failure = ASAuthorizationError(.canceled)
        let model = makeModel()
        await model.continueWithApple()
        #expect(model.attempt == .idle)
        #expect(model.failureCount == 0)
    }

    @Test("Closing the Google sheet isn't an error either")
    func cancelGoogle() {
        let canceled = NSError(domain: kGIDSignInErrorDomain, code: GIDSignInError.Code.canceled.rawValue)
        #expect(SignInFailure.message(for: canceled, method: .google) == nil)
    }

    @Test("A double tap signs in once")
    func doubleTap() async {
        let model = makeModel()
        account.gate = { await model.continueWithApple() }   // second tap, mid sign-in
        await model.continueWithGoogle()
        #expect(account.calls == ["google"])
    }

    @Test("Accounts created by e-mail carry the onboarding name")
    func createAccount() async {
        await makeModel(name: "Ana").createAccount(email: "ana@exemplo.com", password: "12345678")
        #expect(account.calls == ["create Ana ana@exemplo.com"])
    }

    @Test("Wrong password and unknown e-mail read the same", arguments: [
        AuthErrorCode.wrongPassword, .userNotFound, .invalidCredential
    ])
    func sameMessage(code: AuthErrorCode) async {
        account.failure = firebaseError(code)
        let model = makeModel()
        await model.signIn(email: "a@b.com", password: "x")
        #expect(model.errorMessage == "E-mail ou senha não conferem.")
    }

    @Test("Password reset reports whether the request went out")
    func reset() async {
        let model = makeModel()
        #expect(await model.sendPasswordReset(to: "a@b.com"))
        account.failure = firebaseError(.tooManyRequests)
        #expect(await model.sendPasswordReset(to: "a@b.com") == false)
        #expect(model.errorMessage != nil)
    }
}

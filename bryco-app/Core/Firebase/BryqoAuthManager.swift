import FirebaseAuth
import FirebaseCore
import GoogleSignIn
import AuthenticationServices
import CryptoKit

/// Signed-in state and account linking. Main-actor isolated: Firebase Auth, AuthenticationServices
/// and Google Sign-In all call back on the main thread, and the UI reads this state directly.
@MainActor
@Observable
final class BryqoAuthManager: NSObject {
    var currentUID: String? = nil
    var isAnonymous: Bool = true
    var isSignedIn: Bool = false
    /// How the account signs in ("Apple", "Google" or "de e-mail"), or nil while signed out.
    var linkedProviderName: String? = nil
    /// `nil` when the provider didn't share it, as with Apple.
    var email: String? = nil
    var isEmailVerified: Bool = false
    /// The full name on the account, when Google, Apple or the sign-up gave one.
    var displayName: String? = nil

    @ObservationIgnored private var authStateHandle: AuthStateDidChangeListenerHandle?
    /// The Apple sign-in in flight: the raw nonce, the bridge waiting for the delegate and the
    /// controller (kept so cancelling the task can dismiss the sheet).
    @ObservationIgnored private var appleSignIn: (
        nonce: String,
        callback: OneShotContinuation<ASAuthorization>,
        controller: ASAuthorizationController
    )?

    /// Given by Apple when the person confirms who they are, and good for five minutes.
    @ObservationIgnored private var appleAuthorizationCode: String?

    @ObservationIgnored private let usesStoredSession: Bool

    /// - Parameter usesStoredSession: `false` starts signed out and stays so, even on a device with
    ///   an account. In-memory runs need it: their made-up progress must never reach a real backup.
    init(usesStoredSession: Bool = true) {
        self.usesStoredSession = usesStoredSession
        super.init()
        guard usesStoredSession else { return }
        // The stored session is available right away: reading it here keeps the entry screen
        // from flashing for someone who is already signed in.
        apply(Auth.auth().currentUser)
        // Firebase delivers auth state changes on the main thread.
        authStateHandle = Auth.auth().addStateDidChangeListener { [weak self] _, user in
            MainActor.assumeIsolated {
                self?.apply(user)
            }
        }
    }

    isolated deinit {
        if let authStateHandle {
            Auth.auth().removeStateDidChangeListener(authStateHandle)
        }
    }

    private func apply(_ user: User?) {
        guard usesStoredSession else { return }
        BryqoAnalytics.accountChanged(from: currentUID, to: user?.uid)
        currentUID = user?.uid
        isAnonymous = user?.isAnonymous ?? true
        isSignedIn = user != nil
        linkedProviderName = Self.providerName(for: user)
        email = user?.email
        isEmailVerified = user?.isEmailVerified ?? false
        displayName = user?.displayName
    }

    func signInWithApple() async throws {
        try await linkOrSignIn(with: appleCredential().credential)
    }

    /// Presents the Apple sheet. Reads top to bottom: the delegate only forwards its result into
    /// `OneShotContinuation`. Throws on failure (the caller shows it); cancelling the task dismisses
    /// the sheet.
    /// - Returns: the credential, and the code that lets Firebase revoke the authorization.
    private func appleCredential() async throws -> (credential: AuthCredential, authorizationCode: String?) {
        guard appleSignIn == nil else { throw BryqoAuthError.signInInProgress }

        let nonce = try randomNonce()
        let request = ASAuthorizationAppleIDProvider().createRequest()
        // Only what the app uses: the name. It never reads the email, so it doesn't ask for it.
        request.requestedScopes = [.fullName]
        request.nonce = sha256(nonce)

        defer { appleSignIn = nil }
        let authorization = try await OneShotContinuation<ASAuthorization>.run { callback in
            let controller = ASAuthorizationController(authorizationRequests: [request])
            controller.delegate = self
            controller.presentationContextProvider = self
            appleSignIn = (nonce, callback, controller)
            controller.performRequests()
        } onCancel: { [weak self] in
            self?.appleSignIn?.controller.cancel()
        }

        guard
            let appleCredential = authorization.credential as? ASAuthorizationAppleIDCredential,
            let tokenData = appleCredential.identityToken,
            let idToken = String(data: tokenData, encoding: .utf8)
        else {
            throw BryqoAuthError.invalidCredential
        }
        let credential = OAuthProvider.appleCredential(
            withIDToken: idToken,
            rawNonce: nonce,
            fullName: appleCredential.fullName
        )
        return (credential, appleCredential.authorizationCode.flatMap { String(data: $0, encoding: .utf8) })
    }

    func signInWithGoogle() async throws {
        try await linkOrSignIn(with: googleCredential())
    }

    /// Presents Google Sign-In. Throws on failure (the caller shows it).
    /// - Parameter hint: the e-mail of the account to suggest.
    private func googleCredential(hint: String? = nil) async throws -> AuthCredential {
        guard let clientID = FirebaseApp.app()?.options.clientID else {
            throw BryqoAuthError.googleNotConfigured
        }
        guard let presenter = Self.topViewController() else {
            throw BryqoAuthError.noPresenter
        }
        GIDSignIn.sharedInstance.configuration = GIDConfiguration(clientID: clientID)

        let result = try await GIDSignIn.sharedInstance.signIn(withPresenting: presenter, hint: hint)
        guard let idToken = result.user.idToken?.tokenString else {
            throw BryqoAuthError.invalidCredential
        }
        return GoogleAuthProvider.credential(
            withIDToken: idToken,
            accessToken: result.user.accessToken.tokenString
        )
    }

    /// The app no longer creates anonymous accounts, but older installs may still have one:
    /// links `credential` to it so progress stays on the same user. If the
    /// provider account already belongs to another Firebase user, signs in to that user instead.
    private func linkOrSignIn(with credential: AuthCredential) async throws {
        do {
            if let user = Auth.auth().currentUser, user.isAnonymous {
                _ = try await user.link(with: credential)
            } else {
                _ = try await Auth.auth().signIn(with: credential)
            }
        } catch let error as NSError where error.code == AuthErrorCode.credentialAlreadyInUse.rawValue {
            let existing = (error.userInfo[AuthErrorUserInfoUpdatedCredentialKey] as? AuthCredential) ?? credential
            _ = try await Auth.auth().signIn(with: existing)
        }
        apply(Auth.auth().currentUser)
    }

    private static func providerName(for user: User?) -> String? {
        let ids = Set(user?.providerData.map(\.providerID) ?? [])
        if ids.contains("google.com") { return "Google" }
        if ids.contains("apple.com") { return "Apple" }
        if ids.contains("password") { return "de e-mail" }
        return nil
    }

    private static func topViewController() -> UIViewController? {
        let scene = UIApplication.shared.connectedScenes
            .compactMap { $0 as? UIWindowScene }
            .first { $0.activationState == .foregroundActive }
        var top = scene?.keyWindow?.rootViewController
        while let presented = top?.presentedViewController { top = presented }
        return top
    }

    // MARK: - Helpers

    /// A one-time value that ties the Apple credential to this request, so a captured token can't
    /// be replayed. If the system can't produce random bytes, signing in fails rather than
    /// continuing with a predictable nonce.
    private func randomNonce(length: Int = 32) throws -> String {
        var bytes = [UInt8](repeating: 0, count: length)
        guard SecRandomCopyBytes(kSecRandomDefault, bytes.count, &bytes) == errSecSuccess else {
            throw BryqoAuthError.invalidCredential
        }
        let charset = Array("0123456789ABCDEFGHIJKLMNOPQRSTUVXYZabcdefghijklmnopqrstuvwxyz-._")
        return String(bytes.map { charset[Int($0) % charset.count] })
    }

    private func sha256(_ input: String) -> String {
        SHA256.hash(data: Data(input.utf8))
            .compactMap { String(format: "%02x", $0) }
            .joined()
    }
}

// MARK: - ASAuthorizationControllerDelegate

// The delegate no longer holds any logic: it forwards the result to whoever is awaiting it.
extension BryqoAuthManager: ASAuthorizationControllerDelegate {
    func authorizationController(
        controller: ASAuthorizationController,
        didCompleteWithAuthorization authorization: ASAuthorization
    ) {
        appleSignIn?.callback.resume(with: .success(authorization))
    }

    func authorizationController(
        controller: ASAuthorizationController,
        didCompleteWithError error: Error
    ) {
        appleSignIn?.callback.resume(with: .failure(error))
    }
}

// MARK: - ASAuthorizationControllerPresentationContextProviding

extension BryqoAuthManager: ASAuthorizationControllerPresentationContextProviding {
    func presentationAnchor(for controller: ASAuthorizationController) -> ASPresentationAnchor {
        let allScenes = UIApplication.shared.connectedScenes.compactMap { $0 as? UIWindowScene }
        // A running app always has at least one scene — the force-unwrap is safe here
        let scene = allScenes.first(where: { $0.activationState == .foregroundActive }) ?? allScenes.first!
        return scene.keyWindow ?? UIWindow(windowScene: scene)
    }
}

enum BryqoAuthError: LocalizedError {
    case invalidCredential
    case googleNotConfigured
    case noPresenter
    case signInInProgress

    var errorDescription: String? {
        switch self {
        case .invalidCredential: "Credencial inválida."
        case .googleNotConfigured: "O login com Google não está configurado neste app."
        case .noPresenter: "Não foi possível abrir a tela de login."
        case .signInInProgress: "Já existe um login em andamento."
        }
    }
}

extension BryqoAuthManager: ProfileAccount {
    /// The confirmation happens in the browser: only the server knows about it.
    func refresh() async {
        guard usesStoredSession else { return }
        try? await Auth.auth().currentUser?.reload()
        apply(Auth.auth().currentUser)
    }

    func signOut() throws {
        guard usesStoredSession else { return }
        try Auth.auth().signOut()
        GIDSignIn.sharedInstance.signOut()
    }

    func sendEmailVerification() async throws {
        guard usesStoredSession else { return }
        Auth.auth().languageCode = "pt-BR"
        try await Self.signedInUser().sendEmailVerification()
    }

    /// Apple first: whoever has it linked gets its authorization revoked on deletion.
    var signInMethod: SignInMethod? {
        guard currentUID != nil else { return nil }
        let ids = Set(Auth.auth().currentUser?.providerData.map(\.providerID) ?? [])
        if ids.contains("apple.com") { return .apple }
        if ids.contains("google.com") { return .google }
        return ids.contains("password") ? .email : nil
    }

    var loginData: LoginData? {
        guard usesStoredSession, let user = Auth.auth().currentUser else { return nil }
        return LoginData(
            uid: user.uid, email: user.email, name: user.displayName, photoURL: user.photoURL,
            createdAt: user.metadata.creationDate, lastSignInAt: user.metadata.lastSignInDate
        )
    }

    func confirmIdentity(password: String) async throws {
        guard usesStoredSession else { throw BryqoAuthError.invalidCredential }
        let user = try Self.signedInUser()
        switch signInMethod {
        case .email:
            let credential = EmailAuthProvider.credential(withEmail: user.email ?? "", password: password)
            try await user.reauthenticate(with: credential)
        case .google:
            try await user.reauthenticate(with: googleCredential(hint: user.email))
        case .apple:
            let apple = try await appleCredential()
            try await user.reauthenticate(with: apple.credential)
            appleAuthorizationCode = apple.authorizationCode
        case nil:
            throw BryqoAuthError.invalidCredential
        }
    }

    func deleteLogin() async throws {
        guard usesStoredSession else { throw BryqoAuthError.invalidCredential }
        let user = try Self.signedInUser()
        if let appleAuthorizationCode {
            self.appleAuthorizationCode = nil
            do {
                try await Auth.auth().revokeToken(withAuthorizationCode: appleAuthorizationCode)
            } catch {
                // Not a reason to keep the account of someone who asked to leave.
                BryqoAnalytics.recordAppleRevocationFailure(error)
            }
        }
        try await user.delete()
        GIDSignIn.sharedInstance.signOut()
        apply(nil)
    }

    private nonisolated static func signedInUser() throws -> sending User {
        guard let user = Auth.auth().currentUser else { throw BryqoAuthError.invalidCredential }
        return user
    }
}

extension BryqoAuthManager {
    /// Google, Apple or e-mail: not just the anonymous account of an older install.
    var isLinked: Bool { isSignedIn && !isAnonymous }

    func signIn(with provider: AccountProvider) async throws {
        switch provider {
        case .apple: try await signInWithApple()
        case .google: try await signInWithGoogle()
        }
    }
}

extension BryqoAuthManager: EntryAccount {
    func signIn(email: String, password: String) async throws {
        let result = try await Auth.auth().signIn(withEmail: email, password: password)
        apply(result.user)
    }

    func createAccount(name: String?, email: String, password: String) async throws {
        let user = try await Auth.auth().createUser(withEmail: email, password: password).user
        apply(user)
        // The account already exists here: failing to save the name or to send the confirmation
        // must not look like a failed sign-up, so neither is waited for.
        if let name {
            let change = user.createProfileChangeRequest()
            change.displayName = name
            change.commitChanges(completion: nil)
        }
        Auth.auth().languageCode = "pt-BR"
        user.sendEmailVerification(completion: nil)
    }

    func sendPasswordReset(to email: String) async throws {
        Auth.auth().languageCode = "pt-BR"
        do {
            try await Auth.auth().sendPasswordReset(withEmail: email)
        } catch let error as NSError where error.domain == AuthErrorDomain
            && error.code == AuthErrorCode.userNotFound.rawValue {
            // Same answer as for an existing account, so nobody can probe who has one.
        }
    }
}

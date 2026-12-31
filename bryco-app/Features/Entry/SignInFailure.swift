import AuthenticationServices
import FirebaseAuth
import Foundation
import GoogleSignIn

/// Turns sign-in errors into messages that say what to do next.
enum SignInFailure {
    /// `nil` when the person closed the Apple or Google sheet: a choice, not an error.
    static func message(for error: Error, method: SignInMethod) -> String? {
        if isCancellation(error) { return nil }

        switch error {
        case BryqoAuthError.googleNotConfigured: return unavailable
        case BryqoAuthError.signInInProgress: return nil
        default: break
        }

        let nsError = error as NSError
        if nsError.domain == NSURLErrorDomain { return network }
        guard let code = code(of: error) else { return unknown }

        return switch code {
        case .networkError: network
        case .tooManyRequests: "Muitas tentativas seguidas. Espere alguns minutos e tente de novo."
        case .operationNotAllowed: unavailable
        case .emailAlreadyInUse: "Já existe uma conta com esse e-mail. Que tal entrar?"
        case .accountExistsWithDifferentCredential:
            "Esse e-mail já tem uma conta. Entre do mesmo jeito que você usou antes."
        case .weakPassword: "Escolha uma senha mais forte."
        // One message for all of them, so the screen never reveals which e-mails have an account.
        case .invalidCredential, .wrongPassword, .userNotFound, .invalidEmail, .userDisabled:
            method == .email ? "E-mail ou senha não conferem." : unknown
        default: unknown
        }
    }

    static func isTooManyRequests(_ error: Error) -> Bool { code(of: error) == .tooManyRequests }

    /// `nil` for errors that didn't come from Firebase Auth.
    static func code(of error: Error) -> AuthErrorCode? {
        let error = error as NSError
        return error.domain == AuthErrorDomain ? AuthErrorCode(rawValue: error.code) : nil
    }

    static func isCancellation(_ error: Error) -> Bool {
        if let error = error as? ASAuthorizationError { return error.code == .canceled }
        let nsError = error as NSError
        return nsError.domain == kGIDSignInErrorDomain && nsError.code == GIDSignInError.Code.canceled.rawValue
    }

    private static let network = "Sem conexão. Confira a internet e tente de novo."
    private static let unavailable = "Esse jeito de entrar ainda não está disponível."
    private static let unknown = "Algo deu errado. Tente de novo."
}

import FirebaseAuth
import Foundation

/// Turns sign-in errors into messages that say what to do next.
enum SignInFailure {
    /// `nil` when the person closed the Apple or Google sheet: a choice, not an error.
    static func message(for error: Error, method: SignInMethod) -> String? {
        if AccountLinkState.afterFailure(error) == .idle { return nil }

        switch error {
        case BryqoAuthError.googleNotConfigured: return unavailable
        case BryqoAuthError.signInInProgress: return nil
        default: break
        }

        let nsError = error as NSError
        if nsError.domain == NSURLErrorDomain { return network }
        guard nsError.domain == AuthErrorDomain, let code = AuthErrorCode(rawValue: nsError.code) else {
            return unknown
        }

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

    private static let network = "Sem conexão. Confira a internet e tente de novo."
    private static let unavailable = "Esse jeito de entrar ainda não está disponível."
    private static let unknown = "Algo deu errado. Tente de novo."
}

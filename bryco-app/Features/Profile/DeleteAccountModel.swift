import FirebaseAuth
import Foundation
import Observation

/// Deleting the account, in two steps: the person proves who they are, then holds the button.
@Observable
final class DeleteAccountModel: Identifiable {
    enum Step: Equatable { case identity, final }
    enum Work: Equatable { case confirming, deleting }

    private(set) var step = Step.identity
    private(set) var work: Work?
    private(set) var errorMessage: String?
    /// Counts failures, so haptics and the shake also play when the same error repeats.
    private(set) var failureCount = 0
    var password = "" {
        didSet { if password != oldValue { errorMessage = nil } }
    }

    let method: SignInMethod?
    /// The store keeps charging after the account is gone, and the person has to know it first.
    let isSubscribed: Bool
    @ObservationIgnored private let account: any ProfileAccount
    @ObservationIgnored private let delete: () async throws -> Void
    @ObservationIgnored private let now: () -> Date
    @ObservationIgnored private var confirmedAt: Date?

    /// Firebase and Apple take a sign-in as recent for five minutes.
    private static let confirmationLifetime: TimeInterval = 4 * 60

    init(
        account: any ProfileAccount, isSubscribed: Bool = false, now: @escaping () -> Date = Date.init,
        delete: @escaping () async throws -> Void
    ) {
        self.isSubscribed = isSubscribed
        self.account = account
        self.now = now
        self.delete = delete
        method = account.signInMethod
    }

    /// What the confirm button still needs, said by it.
    var missing: String? {
        method == .email && password.isEmpty ? "Digite sua senha" : nil
    }

    func confirmIdentity() async {
        guard work == nil, step == .identity, missing == nil else { return }
        errorMessage = nil
        work = .confirming
        defer { work = nil }
        do {
            try await account.confirmIdentity(password: password)
            password = ""
            confirmedAt = now()
            step = .final
        } catch {
            fail(with: identityMessage(for: error))
        }
    }

    func deleteForever() async {
        guard work == nil, step == .final, let confirmedAt else { return }
        guard now().timeIntervalSince(confirmedAt) < Self.confirmationLifetime else {
            step = .identity
            fail(with: "Passou um tempo desde a confirmação. Confirme de novo para continuar.")
            return
        }
        errorMessage = nil
        work = .deleting
        defer { work = nil }
        do {
            try await delete()
        } catch {
            if SignInFailure.code(of: error) == .requiresRecentLogin { step = .identity }
            fail(with: "Não deu para concluir. Sua conta continua ativa: confira a internet e tente de novo.")
        }
    }

    private func fail(with message: String?) {
        guard let message else { return }
        errorMessage = message
        failureCount += 1
    }

    /// `nil` when the person closed the Apple or Google sheet: a choice, not an error.
    private func identityMessage(for error: any Error) -> String? {
        if SignInFailure.isCancellation(error) || error is CancellationError { return nil }
        return switch SignInFailure.code(of: error) {
        case .tooManyRequests: "Muitas tentativas seguidas. Espere alguns minutos e tente de novo."
        case .networkError: Self.offline
        case .userMismatch, .userNotFound, .wrongPassword, .invalidCredential:
            switch method {
            case .google: "Essa não é a conta Google que você usa no Bryqo. Nada foi apagado."
            case .apple: "Essa não é a conta Apple que você usa no Bryqo. Nada foi apagado."
            case .email, nil: "A senha não confere. Nada foi apagado."
            }
        default:
            (error as NSError).domain == NSURLErrorDomain
                ? Self.offline
                : "Não deu para confirmar agora. Nada foi apagado: tente de novo em instantes."
        }
    }

    private static let offline = "Sem conexão. Nada foi apagado: confira a internet e tente de novo."
}

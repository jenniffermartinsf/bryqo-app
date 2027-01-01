import BryqoDomain
import Foundation
import Observation
import PhotosUI
import SwiftData
import SwiftUI

/// A picked photo on its way to becoming the avatar. The avatar itself (`avatarImage`) is the
/// success state; no photo yet is the empty one.
enum AvatarUpdate: Equatable {
    case idle
    case loading
    case failed(AvatarFailure)
}

enum AvatarFailure: Equatable {
    /// The library didn't hand the photo over (an iCloud photo offline, for one).
    case couldNotLoad
    /// The data isn't an image the app can read.
    case unreadable
    /// The shrunk photo couldn't be written to disk.
    case couldNotSave

    var message: String {
        switch self {
        case .couldNotLoad: "A foto não carregou. Se ela está no iCloud, confira a conexão e tente de novo."
        case .unreadable: "Não consegui ler essa imagem. Escolha outra foto."
        case .couldNotSave: "Não consegui salvar a foto. Tente de novo."
        }
    }
}

/// The Profile screen's data and behaviour. `ProfileView` only draws it and forwards taps.
@Observable
final class ProfileModel {
    private let appState: BryqoAppState
    @ObservationIgnored private let account: ProfileAccount

    private(set) var avatarUpdate: AvatarUpdate = .idle
    @ObservationIgnored private var latestPick = 0
    /// Signing out failed: the person is still in.
    var signOutFailed = false

    init(appState: BryqoAppState, account: ProfileAccount? = nil) {
        self.appState = appState
        self.account = account ?? appState.profileAccount
    }

    // MARK: - Header and stats

    var displayName: String { appState.profile?.displayName ?? DisplayName.fallback }

    var subtitle: String {
        let created = appState.profile?.accountCreatedDate ?? .now
        let month = created.formatted(.dateTime.month(.wide).locale(Locale(identifier: "pt_BR")))
        return "Construindo desde \(month), \(appState.level.name)"
    }

    var streakDays: Int { appState.progress.streakDays }
    var xp: Int { appState.progress.xp }
    var completedLessons: Int { appState.completedLessonCount }
    var avatarImage: UIImage? { appState.avatarImage }

    // MARK: - Avatar

    func loadAvatar() async {
        await appState.loadAvatar()
    }

    func usePhoto(_ item: PhotosPickerItem?) async {
        guard let item else { return }
        await usePhoto { try await item.loadTransferable(type: Data.self) }
    }

    /// `loadPhoto` reads the picked photo; tests pass the data straight in.
    func usePhoto(_ loadPhoto: () async throws -> Data?) async {
        latestPick += 1
        let pick = latestPick
        avatarUpdate = .loading

        // Only the newest pick may change the state: an older one that finishes late is stale.
        func finish(_ update: AvatarUpdate) {
            if pick == latestPick { avatarUpdate = update }
        }

        let photo: Data?
        do {
            photo = try await loadPhoto()
        } catch is CancellationError {
            finish(.idle)  // left the screen mid-load; a newer pick has already moved on
            return
        } catch {
            photo = nil
        }
        guard let photo else {
            finish(.failed(.couldNotLoad))
            return
        }
        do {
            try await appState.setAvatar(photo)
            finish(.idle)
        } catch is CancellationError {
            finish(.idle)
        } catch AvatarError.unreadableImage {
            finish(.failed(.unreadable))
        } catch {
            finish(.failed(.couldNotSave))
        }
    }

    /// Back to the Brix.
    func removePhoto() async {
        latestPick += 1
        avatarUpdate = .idle
        await appState.removeAvatar()
    }

    // MARK: - Settings

    var remindersEnabled: Bool {
        get { appState.notificationsEnabled }
        set { appState.setNotificationsEnabled(newValue) }
    }

    var isReminderBlocked: Bool { appState.isReminderBlocked }

    func resetReviews() {
        appState.resetReviews()
    }

    /// Clearing the profile sends the app back to onboarding (`ContentView` switches on it).
    func restartOnboarding() {
        appState.resetOnboarding()
    }

    // MARK: - Subscription

    /// `nil` without an active subscription.
    var subscription: (plan: String, detail: String, isPurchase: Bool)? {
        guard let status = appState.subscriptionStore.status,
              case .active(let period, let until, let willRenew) = status else { return nil }
        let plan = switch period {
        case .annual: "Plano anual"
        case .monthly: "Plano mensal"
        case nil: "Acesso liberado"
        }
        // Offline, the date the store kept may have passed already: none is better than a wrong one.
        let day = until.flatMap { $0 >= appState.today ? Self.dateText($0, today: appState.today) : nil }
        let detail = switch (day, willRenew) {
        case (let day?, true): "Renova em \(day)"
        case (let day?, false): "Acesso até \(day)"
        case (nil, true): "Renovação automática"
        case (nil, false): status.isPurchase ? "Não vai renovar" : "Sem cobrança"
        }
        return (plan, detail, status.isPurchase)
    }

    /// "22 de janeiro" this year, "1º de dezembro de 2027" in another one.
    static func dateText(_ day: CalendarDay, today: CalendarDay) -> String {
        let month = day.date(in: .current).formatted(.dateTime.month(.wide).locale(Locale(identifier: "pt_BR")))
        let text = "\(day.day == 1 ? "1º" : "\(day.day)") de \(month)"
        return day.year == today.year ? text : "\(text) de \(day.year)"
    }

    // MARK: - Account

    var accountName: String {
        account.email ?? account.linkedProviderName.map { "Conta \($0)" } ?? "Nenhuma conta"
    }

    /// `nil` without an e-mail to confirm.
    var isEmailVerified: Bool? { account.email == nil ? nil : account.isEmailVerified }

    func rename(to name: String) { appState.rename(to: name) }

    func refreshAccount() async { await account.refresh() }

    /// The progress stays on the device; `ContentView` goes back to the entry screen.
    func signOut() {
        do { try account.signOut() } catch { signOutFailed = true }
    }

    // MARK: - Confirming the e-mail

    enum EmailVerification: Equatable {
        case idle, sending, sent, tooSoon, failed

        var message: String {
            switch self {
            case .idle:
                "Confirme pelo link que enviamos para o seu e\u{2011}mail. Não chegou? Procure no spam ou toque aqui para reenviar."
            case .sending: "Enviando um novo link…"
            case .sent: "Enviamos um novo link. Se não aparecer, procure por “bryqo-app” no spam."
            case .tooSoon: "Já enviamos um link há pouco. Espere alguns minutos antes de pedir outro."
            case .failed: "Não deu para enviar agora. Confira a internet e tente de novo."
            }
        }
    }

    private(set) var emailVerification = EmailVerification.idle

    func resendEmailVerification() async {
        guard emailVerification != .sending else { return }
        emailVerification = .sending
        do {
            try await account.sendEmailVerification()
            emailVerification = .sent
        } catch {
            emailVerification = SignInFailure.isTooManyRequests(error) ? .tooSoon : .failed
        }
    }

    // MARK: - A copy of the data

    enum ExportStatus: Equatable {
        case idle, gathering, saved, offline, failed

        var message: String {
            switch self {
            case .idle: "Uma cópia do que o Bryqo guarda sobre você."
            case .gathering: "Reunindo seus dados…"
            case .saved: "Pronto! A cópia está no lugar que você escolheu."
            case .offline: "Não deu para ler sua conta. Confira a internet e tente de novo."
            case .failed: "Não deu para salvar o arquivo. Tente de novo em outra pasta."
            }
        }
    }

    private(set) var exportStatus = ExportStatus.idle

    /// `nil` when the account couldn't be read: an incomplete copy wouldn't do.
    func gatherPersonalData() async -> PersonalDataFile? {
        guard exportStatus != .gathering else { return nil }
        exportStatus = .gathering
        do {
            let file = PersonalDataFile(json: try await appState.personalData(login: account.loginData).json())
            exportStatus = .idle
            return file
        } catch {
            exportStatus = .offline
            return nil
        }
    }

    func exportFinished(_ result: Result<URL, any Error>) {
        if case .success = result { exportStatus = .saved } else { exportStatus = .failed }
    }

    // MARK: - Deleting the account

    var canDeleteAccount: Bool { account.signInMethod != nil }

    func deleteAccount() { appState.askToDeleteAccount() }
}

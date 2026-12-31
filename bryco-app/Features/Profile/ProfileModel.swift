import BryqoDomain
import Foundation
import Observation
import PhotosUI
import SwiftData
import SwiftUI

/// What the Profile screen needs from the account: Firebase in the app, a fake in tests.
protocol ProfileAccount: AnyObject {
    /// `nil` when the provider didn't share it.
    var email: String? { get }
    var isEmailVerified: Bool { get }
    var linkedProviderName: String? { get }
    /// Asks the server whether the e-mail was confirmed since the last time.
    func refresh() async
    func signOut() throws
}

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
        self.account = account ?? appState.authManager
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

    // MARK: - Settings

    var remindersEnabled: Bool {
        get { appState.notificationsEnabled }
        set { appState.setNotificationsEnabled(newValue) }
    }

    func resetReviews() {
        appState.resetReviews()
    }

    /// Clearing the profile sends the app back to onboarding (`ContentView` switches on it).
    func restartOnboarding() {
        appState.resetOnboarding()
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

    var export: ProgressExport {
        ProgressExport(
            state: appState.userState, reviews: appState.fetchReviews(.init()).map(\.reviewState),
            lessonTitle: { [appState] in appState.lesson(for: $0)?.title }
        )
    }
}

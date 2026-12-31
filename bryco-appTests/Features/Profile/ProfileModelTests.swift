import BryqoDomain
import Foundation
import Testing
@testable import bryco_app

/// Stands in for Firebase.
final class FakeAccount: ProfileAccount {
    var email: String?
    var isEmailVerified = false
    var linkedProviderName: String?
    var signOutFailure: Error?
    private(set) var signOuts = 0

    func refresh() async {}

    func signOut() throws {
        if let signOutFailure { throw signOutFailure }
        signOuts += 1
    }
}

@MainActor
@Suite("Profile model")
struct ProfileModelTests {
    let appState = BryqoAppState(inMemory: true)
    let account = FakeAccount()

    private var model: ProfileModel { ProfileModel(appState: appState, account: account) }

    private func createProfile(_ name: String = "Ana", created: Date = .now) {
        appState.profile = OnboardingProfile(
            displayName: name, experience: "", goal: "", dailyGoalMinutes: 10, accountCreatedDate: created
        )
    }

    @Test("The subtitle shows the month the account was created and the level")
    func subtitle() throws {
        createProfile(created: try #require(Calendar.current.date(from: DateComponents(year: 2026, month: 3, day: 10))))

        #expect(model.displayName == "Ana")
        #expect(model.subtitle == "Construindo desde março, Aprendiz")
    }

    @Test("Without a profile, the name falls back to \"construtor\"")
    func nameFallback() {
        appState.profile = nil

        #expect(model.displayName == "construtor")
    }

    @Test("Renaming trims the name, and a blank one changes nothing")
    func rename() {
        createProfile()
        let model = model

        model.rename(to: "  Bia ")
        #expect(model.displayName == "Bia")
        model.rename(to: "   ")
        #expect(model.displayName == "Bia")
    }

    @Test("The account shows its e-mail and whether it was confirmed")
    func email() {
        account.email = "ana@example.com"
        account.isEmailVerified = true

        #expect(model.accountName == "ana@example.com")
        #expect(model.isEmailVerified == true)
    }

    @Test("Without an e-mail, the account shows how the person signs in and nothing to confirm")
    func hiddenEmail() {
        account.linkedProviderName = "Apple"

        #expect(model.accountName == "Conta Apple")
        #expect(model.isEmailVerified == nil)
    }

    @Test("Signing out keeps the progress on the device")
    func signOut() {
        createProfile()
        model.signOut()

        #expect(account.signOuts == 1)
        #expect(appState.profile?.displayName == "Ana")
    }

    @Test("A failed sign-out is shown")
    func signOutFails() {
        account.signOutFailure = BryqoAuthError.invalidCredential
        let model = model
        model.signOut()

        #expect(model.signOutFailed)
    }

    @Test("The exported file has the progress in readable JSON")
    func export() throws {
        createProfile()
        appState.progress.xp = 30
        appState.progress.activityDates = [CalendarDay(iso: "2026-12-31")!, CalendarDay(iso: "2026-12-30")!]
        appState.scheduleReview(lessonId: "unknown", mistakeCount: 0)

        let json = try #require(try JSONSerialization.jsonObject(with: model.export.json()) as? [String: Any])

        #expect(json["nome"] as? String == "Ana")
        #expect(json["xp"] as? Int == 30)
        #expect(json["dias_de_estudo"] as? [String] == ["2026-12-30", "2026-12-31"])
        #expect((json["revisoes"] as? [Any])?.count == 1)
    }
}

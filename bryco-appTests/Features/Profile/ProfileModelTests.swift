import BryqoDomain
import FirebaseAuth
import Foundation
import Testing
import UIKit
@testable import bryco_app

@MainActor
@Suite("Profile model")
struct ProfileModelTests {
    private let cloud = FakeCloudStore(.notFound)
    private let appState: BryqoAppState
    private let account = FakeAccount()
    private let store = FakeSubscriptionStore()

    init() {
        appState = BryqoAppState(inMemory: true, cloudStore: cloud, signedInUID: { "ana" }, subscriptionStore: store)
    }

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

    @Test("Asking for a new confirmation link says how it went")
    func resendVerification() async {
        let model = model
        await model.resendEmailVerification()
        #expect(model.emailVerification == .sent)

        account.verificationFailure = authError(.tooManyRequests)
        await model.resendEmailVerification()
        #expect(model.emailVerification == .tooSoon)

        account.verificationFailure = authError(.networkError)
        await model.resendEmailVerification()
        #expect(model.emailVerification == .failed)
        #expect(account.verificationsSent == 1)
    }

    @Test("Going back to the Brix deletes the photo from the device")
    func removePhoto() async throws {
        let model = model
        await model.usePhoto { UIImage(systemName: "star")?.pngData() }
        #expect(model.avatarImage != nil)

        await model.removePhoto()
        await model.loadAvatar()

        #expect(model.avatarImage == nil)
    }

    @Test("The copy of the data has everything, in readable JSON")
    func personalData() async throws {
        cloud.lessonRecords = .success([LessonRecord(lessonId: "logica_1", completedAt: .now, mistakes: 2)])
        account.loginData = LoginData(
            uid: "ana", email: "ana@example.com", name: "Ana", photoURL: nil, createdAt: .now, lastSignInAt: nil
        )
        createProfile()
        appState.progress.xp = 30
        appState.progress.activityDates = [CalendarDay(iso: "2026-12-31")!, CalendarDay(iso: "2026-12-30")!]
        appState.scheduleReview(lessonId: "unknown", mistakeCount: 0)
        _ = appState.failChallenge("par-ou-impar")
        store.status = .active(period: .annual, until: CalendarDay(iso: "2027-12-31"), willRenew: true)

        let file = try #require(await model.gatherPersonalData())
        let json = try #require(try JSONSerialization.jsonObject(with: file.json) as? [String: Any])
        let progress = try #require(json["progresso"] as? [String: Any])

        #expect((json["conta"] as? [String: Any])?["email"] as? String == "ana@example.com")
        #expect((json["suas_escolhas"] as? [String: Any])?["nome"] as? String == "Ana")
        #expect(progress["xp"] as? Int == 30)
        #expect(progress["dias_de_estudo"] as? [String] == ["2026-12-30", "2026-12-31"])
        #expect((json["registro_das_licoes"] as? [[String: Any]])?.first?["erros"] as? Int == 2)
        #expect((json["revisoes"] as? [Any])?.count == 1)
        #expect((json["desafios"] as? [Any])?.count == 1)
        let subscription = try #require(json["assinatura"] as? [String: Any])
        #expect(subscription["plano"] as? String == "ANNUAL")
        #expect(subscription["valida_ate"] as? String == "2027-12-31")
        #expect(subscription["renova_sozinha"] as? Bool == true)
    }

    @Test("The subscription shows its plan and until when it goes")
    func subscription() {
        #expect(model.subscription == nil)

        let tomorrow = appState.today.adding(days: 1)
        let day = ProfileModel.dateText(tomorrow, today: appState.today)
        store.status = .active(period: .annual, until: tomorrow, willRenew: true)
        #expect(model.subscription?.plan == "Plano anual")
        #expect(model.subscription?.detail == "Renova em \(day)")

        store.status = .active(period: .monthly, until: tomorrow, willRenew: false)
        #expect(model.subscription?.detail == "Acesso até \(day)")

        // Offline, the stored date is already in the past.
        store.status = .active(period: .monthly, until: appState.today.adding(days: -1), willRenew: true)
        #expect(model.subscription?.detail == "Renovação automática")

        store.status = .active(period: nil, until: nil, willRenew: false)
        #expect(model.subscription?.detail == "Sem cobrança")
        #expect(model.subscription?.isPurchase == false)
    }

    @Test("Dates show the year only when it is another one")
    func dates() throws {
        let today = try #require(CalendarDay(iso: "2026-12-31"))
        #expect(ProfileModel.dateText(try #require(CalendarDay(iso: "2027-01-01")), today: today) == "1º de janeiro de 2027")
        #expect(ProfileModel.dateText(try #require(CalendarDay(iso: "2026-12-22")), today: today) == "22 de dezembro")
    }

    @Test("Deleting the account warns only who bought a subscription")
    func deletionWarning() {
        appState.askToDeleteAccount()
        #expect(appState.accountDeletion?.isSubscribed == false)
        store.status = .active(period: .monthly, until: nil, willRenew: true)
        appState.askToDeleteAccount()
        #expect(appState.accountDeletion?.isSubscribed == true)
    }

    @Test("Offline there is no copy: an incomplete one wouldn't do")
    func personalDataOffline() async {
        cloud.lessonRecords = .failure(URLError(.notConnectedToInternet))
        let model = model

        #expect(await model.gatherPersonalData() == nil)
        #expect(model.exportStatus == .offline)
    }
}

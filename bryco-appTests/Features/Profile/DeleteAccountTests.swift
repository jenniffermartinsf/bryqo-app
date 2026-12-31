import AuthenticationServices
import BryqoDomain
import FirebaseAuth
import Foundation
import SwiftData
import Testing
import UIKit
@testable import bryco_app

@MainActor
@Suite("Deleting the account")
final class DeleteAccountTests {
    private let cloud = FakeCloudStore(.notFound)
    private let account = FakeAccount()
    private let clock = TestClock()
    private let state: BryqoAppState

    init() {
        state = BryqoAppState(inMemory: true, cloudStore: cloud, signedInUID: { "ana" })
        state.profileAccount = account
    }

    private func makeModel() -> DeleteAccountModel {
        DeleteAccountModel(account: account, now: { [clock] in clock.now }) { [state] in try await state.deleteAccount() }
    }

    /// Someone who used everything the app has.
    private func study() async throws {
        await state.syncWithCloud()
        state.ageCheck = .adult
        state.completeOnboarding(
            displayName: "Ana", experience: .learning, goal: .interviews, obstacle: .forgets, dailyGoal: .regular
        )
        state.completeLesson(BryqoContent.logicaUnit.lessons[0])
        state.selectedTrackId = "base"
        state.setNotificationsEnabled(true)
        state.defaults.set("google", forKey: EntryModel.lastUsedKey)
        let question = try #require(await state.content.questions().first)
        state.recordAnswer(to: question, isCorrect: true)
        state.modelContext.insert(ConceptMastery(lessonId: question.lessonId, level: .understand))
        state.completeTraining(correctCount: 1)
        _ = state.failChallenge("par-ou-impar")
        try await state.setAvatar(try #require(UIImage(systemName: "star")?.pngData()))
    }

    private func rowCount() throws -> Int {
        let context = state.modelContext
        return try context.fetchCount(FetchDescriptor<LessonReview>())
            + context.fetchCount(FetchDescriptor<PracticeAnswerRecord>())
            + context.fetchCount(FetchDescriptor<ConceptMastery>())
            + context.fetchCount(FetchDescriptor<ChallengeRecord>())
            + context.fetchCount(FetchDescriptor<TrainingDay>())
    }

    @Test("Backup, login and device go, and the app is as on the first day")
    func deletesEverything() async throws {
        try await study()
        #expect(try rowCount() == 5)
        state.askToDeleteAccount()
        let model = try #require(state.accountDeletion)
        model.password = "segredo"

        await model.confirmIdentity()
        #expect(model.step == .final)
        #expect(model.password.isEmpty)
        #expect(cloud.deletedUIDs.isEmpty, "Confirming who you are deletes nothing")
        await model.deleteForever()

        #expect(cloud.deletedUIDs == ["ana"])
        #expect(account.deletions == 1)
        #expect(state.profile == nil)
        #expect(state.progress.xp == 0)
        #expect(state.progress.completedLessonIds.isEmpty)
        #expect(try rowCount() == 0)
        #expect(state.ageCheck == .pending)
        #expect(state.accountDeletion == nil, "The sheet closes with the account")
        #expect(state.learningObstacle == nil)
        #expect(!state.notificationsEnabled)
        #expect(state.avatarImage == nil)
        await state.loadAvatar()
        #expect(state.avatarImage == nil)
        #expect(state.ownerUID == nil)
        #expect(state.defaults.string(forKey: EntryModel.lastUsedKey) == nil)
        #expect(state.defaults.string(forKey: "bryqo.selectedTrackId") == nil)
    }

    @Test("A wrong password deletes nothing")
    func wrongPassword() async throws {
        try await study()
        account.identityFailure = authError(.invalidCredential)
        let model = makeModel()
        model.password = "errada"

        await model.confirmIdentity()
        await model.deleteForever()

        #expect(model.step == .identity)
        #expect(model.errorMessage == "A senha não confere. Nada foi apagado.")
        #expect(model.failureCount == 1)
        #expect(cloud.deletedUIDs.isEmpty)
        #expect(state.profile != nil)
        model.password = "outra"
        #expect(model.errorMessage == nil)
    }

    @Test("Another Google or Apple account deletes nothing", arguments: [SignInMethod.google, .apple])
    func wrongAccount(method: SignInMethod) async {
        account.signInMethod = method
        account.identityFailure = authError(.userMismatch)
        let model = makeModel()

        await model.confirmIdentity()

        #expect(model.step == .identity)
        #expect(model.errorMessage?.hasPrefix("Essa não é a conta \(method == .google ? "Google" : "Apple")") == true)
    }

    @Test("Closing the provider's sheet is a choice, not an error")
    func cancelled() async {
        account.signInMethod = .apple
        account.identityFailure = ASAuthorizationError(.canceled)
        let model = makeModel()

        await model.confirmIdentity()

        #expect(model.step == .identity)
        #expect(model.errorMessage == nil)
        #expect(model.work == nil)
    }

    @Test("Without a password there is nothing to send")
    func emptyPassword() async {
        let model = makeModel()
        await model.confirmIdentity()

        #expect(model.missing != nil)
        #expect(account.passwords.isEmpty)
    }

    @Test("If the backup can't be deleted, the login and the device stay")
    func backupFails() async throws {
        try await study()
        cloud.deletionFailure = URLError(.timedOut)
        let model = makeModel()
        model.password = "segredo"
        await model.confirmIdentity()

        await model.deleteForever()

        #expect(account.deletions == 0)
        #expect(state.profile?.displayName == "Ana")
        #expect(try rowCount() == 5)
        #expect(model.errorMessage?.contains("Sua conta continua ativa") == true)

        cloud.deletionFailure = nil
        await model.deleteForever()
        #expect(state.profile == nil, "Trying again works")
    }

    @Test("If the login can't be deleted, the backup is made again")
    func loginFails() async throws {
        try await study()
        let backups = cloud.reconciled.count
        account.deletionFailure = authError(.requiresRecentLogin)
        let model = makeModel()
        model.password = "segredo"
        await model.confirmIdentity()

        await model.deleteForever()
        await state.syncWithCloud()
        await Task.yield()

        #expect(model.step == .identity, "The person has to confirm again")
        #expect(state.profile != nil)
        #expect(cloud.reconciled.count > backups)
        #expect(cloud.reconciled.last?.backup.state.progress.xp == state.progress.xp)
    }

    @Test("Nothing is written to the backup while it's being deleted")
    func noWritesMeanwhile() async throws {
        try await study()
        let saves = cloud.states.count
        let backups = cloud.reconciled.count
        cloud.onDeleteAll = { [state] in
            state.rename(to: "Bia")
            await state.syncWithCloud()
        }

        try await state.deleteAccount()

        #expect(cloud.states.count == saves)
        #expect(cloud.reconciled.count == backups)
    }

    @Test("A sync already running doesn't bring the backup back")
    func syncInFlight() async throws {
        cloud.onLoad = { [state] in state.isDeletingAccount = true }

        await state.syncWithCloud()

        #expect(cloud.reconciled.isEmpty)
        #expect(state.ownerUID == nil)
    }

    @Test("A confirmation that got old has to be made again")
    func oldConfirmation() async {
        let model = makeModel()
        model.password = "segredo"
        await model.confirmIdentity()
        clock.now += 5 * 60

        await model.deleteForever()

        #expect(model.step == .identity)
        #expect(cloud.deletedUIDs.isEmpty)
    }
}

import BryqoDomain
import Foundation
import SwiftData
import Testing
@testable import bryco_app

/// A cloud backup that answers with a fixed result and records every write.
private final class FakeCloudStore: UserCloudStore {
    var loadResult: CloudLoadResult
    /// Runs in the middle of the download.
    var onLoad: () -> Void = {}
    private(set) var reconciled: [(backup: CloudBackup, uid: String)] = []
    private(set) var states: [UserState] = []
    private(set) var reviews: [ReviewState] = []
    private(set) var lessons: [String] = []
    private(set) var mastery: [String: MasteryLevel] = [:]
    private(set) var solvedChallenges: Set<String> = []
    private(set) var reviewDeletions = 0

    var hasWrites: Bool { !(reconciled.isEmpty && states.isEmpty && reviews.isEmpty && lessons.isEmpty) }

    init(_ loadResult: CloudLoadResult) { self.loadResult = loadResult }

    func load(uid: String) async -> CloudLoadResult {
        onLoad()
        return loadResult
    }
    func saveReconciled(_ backup: CloudBackup, uid: String) { reconciled.append((backup, uid)) }
    func save(_ state: UserState, uid: String) { states.append(state) }
    func saveReviews(_ reviews: [ReviewState], uid: String) { self.reviews += reviews }
    func saveMastery(_ mastery: [String: MasteryLevel], uid: String) { self.mastery = mastery }
    func saveSolvedChallenges(_ ids: Set<String>, uid: String) { solvedChallenges = ids }
    func deleteReviews(uid: String) { reviewDeletions += 1 }
    func saveLessonProgress(lessonId: String, mistakes: Int, uid: String) { lessons.append(lessonId) }
}

/// How local progress and the cloud backup are joined, especially without internet and when the
/// account changes.
@MainActor
@Suite("Cloud sync")
final class CloudSyncTests {
    private var account: String? = "ana"
    private let lesson = BryqoContent.logicaUnit.lessons[0]

    private func makeState(_ cloud: FakeCloudStore) -> BryqoAppState {
        BryqoAppState(inMemory: true, cloudStore: cloud, signedInUID: { [unowned self] in account })
    }

    private func backup(xp: Int, lessons: Set<String> = [], name: String? = nil) -> CloudBackup {
        CloudBackup(state: UserState(
            profile: name.map {
                OnboardingProfile(displayName: $0, experience: "learning", goal: "interviews", dailyGoalMinutes: 15, accountCreatedDate: .now)
            },
            progress: UserProgress(completedLessonIds: lessons, xp: xp, heartsUpdatedAt: .now)
        ))
    }

    private func count<Row: PersistentModel>(_ type: Row.Type, in state: BryqoAppState) throws -> Int {
        try state.modelContext.fetchCount(FetchDescriptor<Row>())
    }

    @Test("Offline, nothing is written: a reinstall never replaces the backup with empty progress")
    func offline() async {
        let cloud = FakeCloudStore(.unavailable)
        let state = makeState(cloud)

        await state.syncWithCloud()
        state.completeOnboarding(displayName: "Ana", experience: .learning, goal: .interviews, dailyGoal: .regular)
        state.completeLesson(lesson)

        #expect(!cloud.hasWrites)
        #expect(state.isLessonCompleted(lesson))
    }

    @Test("Firm concepts and solved challenges go to the backup")
    func practiceIsBackedUp() async throws {
        let cloud = FakeCloudStore(.notFound)
        let state = makeState(cloud)
        await state.syncWithCloud()
        let question = try #require(await state.content.questions().first { $0.level == .understand })
        let yesterday = Date.now.addingTimeInterval(-86_400)
        state.modelContext.insert(PracticeAnswerRecord(PracticeAnswer(
            questionId: question.id, lessonId: question.lessonId, level: .understand, isCorrect: true, answeredAt: yesterday
        )))
        state.modelContext.insert(PracticeAnswerRecord(PracticeAnswer(
            questionId: question.id, lessonId: question.lessonId, level: .understand, isCorrect: true, answeredAt: yesterday
        )))

        state.recordAnswer(to: question, isCorrect: true)
        _ = state.solveChallenge("par-ou-impar")

        #expect(cloud.mastery == [question.lessonId: .understand])
        #expect(cloud.solvedChallenges == ["par-ou-impar"])
    }

    @Test("Signed out, the cloud isn't touched")
    func signedOut() async {
        account = nil
        let cloud = FakeCloudStore(.notFound)

        await makeState(cloud).syncWithCloud()

        #expect(!cloud.hasWrites)
    }

    @Test("A backup the server confirms is missing is created from local progress")
    func firstBackup() async {
        let cloud = FakeCloudStore(.notFound)
        let state = makeState(cloud)
        state.completeLesson(lesson)

        await state.syncWithCloud()

        #expect(cloud.reconciled.count == 1)
        #expect(cloud.reconciled.first?.uid == "ana")
        #expect(cloud.reconciled.first?.backup.state.progress.completedLessonIds == [lesson.id])
        #expect(cloud.reconciled.first?.backup.reviews.map(\.lessonId) == [lesson.id])
    }

    @Test("Back online, what was done offline and the backup add up")
    func reconnect() async {
        let cloud = FakeCloudStore(.unavailable)
        let state = makeState(cloud)
        await state.syncWithCloud()
        state.completeLesson(lesson)

        cloud.loadResult = .found(backup(xp: 900, lessons: ["outra"], name: "Ana"))
        await state.syncWithCloud()

        #expect(state.progress.xp == 900)
        #expect(state.progress.completedLessonIds == [lesson.id, "outra"])
        #expect(state.profile?.displayName == "Ana")
        #expect(cloud.reconciled.last?.backup.state == state.userState)
    }

    @Test("Once reconciled, each lesson goes to the cloud with its review")
    func laterSaves() async {
        let cloud = FakeCloudStore(.notFound)
        let state = makeState(cloud)
        await state.syncWithCloud()

        state.completeLesson(lesson)

        #expect(cloud.states.last?.progress.completedLessonIds == [lesson.id])
        #expect(cloud.reviews.map(\.lessonId) == [lesson.id])
        #expect(cloud.lessons == [lesson.id])

        state.resetReviews()
        #expect(cloud.reviewDeletions == 1)
    }

    @Test("Reviews, mastery and solved challenges come from the cloud, one row each")
    func practiceComesDown() async throws {
        var remote = backup(xp: 10)
        remote.reviews = [ReviewState(lessonId: lesson.id, repetitions: 3)]
        remote.mastery = ["a": .interview]
        remote.solvedChallengeIds = ["desafio"]
        let state = makeState(FakeCloudStore(.found(remote)))

        await state.syncWithCloud()
        await state.syncWithCloud()

        #expect(state.review(for: lesson.id)?.repetitions == 3)
        #expect(try state.modelContext.fetch(FetchDescriptor<ConceptMastery>()).map(\.level) == [3])
        #expect(try state.modelContext.fetch(FetchDescriptor<ChallengeRecord>()).map(\.progress.isSolved) == [true])
    }

    @Test("Another account on the same device never gets the progress of the previous one", arguments: [false, true])
    func anotherAccount(hasBackup: Bool) async throws {
        let cloud = FakeCloudStore(.notFound)
        let state = makeState(cloud)
        state.completeOnboarding(displayName: "Ana", experience: .learning, goal: .interviews, dailyGoal: .regular)
        state.completeLesson(lesson)
        state.modelContext.insert(PracticeAnswerRecord(PracticeAnswer(
            questionId: "q", lessonId: lesson.id, level: .apply, isCorrect: true, answeredAt: .now
        )))
        state.modelContext.insert(TrainingDay(day: state.today, count: 1))
        await state.syncWithCloud()

        account = "bia"
        cloud.loadResult = hasBackup ? .found(backup(xp: 50, lessons: ["da-bia"], name: "Bia")) : .notFound
        await state.syncWithCloud()

        #expect(state.progress.xp == (hasBackup ? 50 : 0))
        #expect(state.progress.completedLessonIds == (hasBackup ? ["da-bia"] : []))
        #expect(state.profile?.displayName == (hasBackup ? "Bia" : "Ana"))
        #expect(try count(LessonReview.self, in: state) == 0)
        #expect(try count(PracticeAnswerRecord.self, in: state) == 0)
        #expect(try count(TrainingDay.self, in: state) == 0)
        #expect(cloud.reconciled.last?.uid == "bia")
        #expect(cloud.reconciled.last?.backup.reviews.isEmpty == true)
    }

    @Test("Another account offline: nothing changes and nothing is written to it")
    func anotherAccountOffline() async {
        let cloud = FakeCloudStore(.notFound)
        let state = makeState(cloud)
        await state.syncWithCloud()

        account = "bia"
        cloud.loadResult = .unavailable
        await state.syncWithCloud()
        state.completeLesson(lesson)

        #expect(cloud.states.isEmpty)
        #expect(cloud.reconciled.map(\.uid) == ["ana"])
    }

    @Test("Signing out during the download discards it")
    func signOutMidway() async {
        let cloud = FakeCloudStore(.found(backup(xp: 900)))
        cloud.onLoad = { [unowned self] in account = nil }
        let state = makeState(cloud)

        await state.syncWithCloud()

        #expect(state.progress.xp == 0)
        #expect(!cloud.hasWrites)
    }

    @Test("In memory, the account signed in on this device is never used")
    func inMemoryIgnoresTheDeviceAccount() async {
        let cloud = FakeCloudStore(.notFound)
        let state = BryqoAppState(inMemory: true, cloudStore: cloud)

        // The profile asks for it again when it opens.
        await state.authManager.refresh()

        #expect(state.signedInUID() == nil)
        #expect(!state.authManager.isSignedIn)

        await state.syncWithCloud()
        state.completeLesson(lesson)

        #expect(!cloud.hasWrites)
    }
}

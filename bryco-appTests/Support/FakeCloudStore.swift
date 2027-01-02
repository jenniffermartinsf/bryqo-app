import BryqoDomain
import Foundation
@testable import bryco_app

/// A cloud backup that answers with a fixed result and records every write.
final class FakeCloudStore: UserCloudStore {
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
    /// Every photo sent, in order; `nil` is a removal.
    private(set) var photos: [Data?] = []
    /// `false` is what happens offline, or when the published rules refuse the photo.
    var acceptsPhotos = true
    func savePhoto(_ photo: Data?, uid: String) async -> Bool {
        photos.append(photo)
        return acceptsPhotos
    }
    func saveLessonProgress(lessonId: String, mistakes: Int, uid: String) { lessons.append(lessonId) }

    var lessonRecords: Result<[LessonRecord], any Error> = .success([])
    func loadLessonRecords(uid: String) async throws -> [LessonRecord] { try lessonRecords.get() }

    var deletionFailure: (any Error)?
    /// Runs in the middle of the deletion.
    var onDeleteAll: () async -> Void = {}
    private(set) var deletedUIDs: [String] = []
    func deleteAll(uid: String) async throws {
        await onDeleteAll()
        if let deletionFailure { throw deletionFailure }
        deletedUIDs.append(uid)
    }
}

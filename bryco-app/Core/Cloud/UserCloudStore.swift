import BryqoDomain
import Foundation

/// What a read of the user's cloud backup actually told us.
///
/// "Could not read" and "there is nothing there" must never be confused: treating an offline
/// read as an empty backup would push empty local progress over the real one.
enum CloudLoadResult {
    /// The backup exists and was read. `photo` is the profile photo, a small JPEG.
    case found(CloudBackup, photo: Data? = nil)
    /// The server confirmed there is no backup yet.
    case notFound
    /// We could not find out (offline, timeout, permission…). Nothing should be written.
    case unavailable
}

/// The cloud backup of the user's progress. Abstracted so sync logic can be tested without a network.
///
/// Writes don't wait for the server: offline, they are queued and sent when the connection is back.
protocol UserCloudStore {
    func load(uid: String) async -> CloudLoadResult
    /// Everything, right after joining the device with the backup.
    func saveReconciled(_ backup: CloudBackup, uid: String)
    func save(_ state: UserState, uid: String)
    /// Adds or updates these reviews; the others stay.
    func saveReviews(_ reviews: [ReviewState], uid: String)
    func deleteReviews(uid: String)
    func saveMastery(_ mastery: [String: MasteryLevel], uid: String)
    /// Every one solved so far: the list is replaced whole.
    func saveSolvedChallenges(_ ids: Set<String>, uid: String)
    /// The profile photo; `nil` removes it. Unlike the others, waits for the server and says whether
    /// it was kept.
    func savePhoto(_ photo: Data?, uid: String) async -> Bool
    func saveLessonProgress(lessonId: String, mistakes: Int, uid: String)
    /// What `saveLessonProgress` wrote, read from the server. Throws when it can't be reached.
    func loadLessonRecords(uid: String) async throws -> [LessonRecord]
    /// Deletes the whole backup and waits for the server to confirm. The login can't go before it:
    /// without the login, nobody reaches this data any more.
    func deleteAll(uid: String) async throws
}

nonisolated struct LessonRecord: Equatable, Sendable {
    let lessonId: String
    let completedAt: Date?
    let mistakes: Int
}

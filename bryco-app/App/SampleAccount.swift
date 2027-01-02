#if DEBUG
import BryqoDomain
import FirebaseAuth
import Foundation

/// The made-up account of the UI tests. Its password is anything but "errada".
final class SampleAccount: ProfileAccount {
    static let uid = "conta-de-exemplo"

    private(set) var email: String? = "voce@exemplo.com"
    let isEmailVerified = false
    let linkedProviderName: String? = "de e-mail"
    let signInMethod: SignInMethod? = .email

    var loginData: LoginData? {
        LoginData(uid: Self.uid, email: email, name: "Jenni", photoURL: nil, createdAt: .now, lastSignInAt: .now)
    }

    func refresh() async {}
    func sendEmailVerification() async throws {}
    func signOut() throws {}

    func confirmIdentity(password: String) async throws {
        if password == "errada" { throw NSError(domain: AuthErrorDomain, code: AuthErrorCode.wrongPassword.rawValue) }
    }

    func deleteLogin() async throws { email = nil }
}

/// A backup that keeps nothing.
final class SampleCloudStore: UserCloudStore {
    func load(uid: String) async -> CloudLoadResult { .notFound }
    func saveReconciled(_ backup: CloudBackup, uid: String) {}
    func save(_ state: UserState, uid: String) {}
    func saveReviews(_ reviews: [ReviewState], uid: String) {}
    func deleteReviews(uid: String) {}
    func saveMastery(_ mastery: [String: MasteryLevel], uid: String) {}
    func saveSolvedChallenges(_ ids: Set<String>, uid: String) {}
    func savePhoto(_ photo: Data?, uid: String) async -> Bool { true }
    func saveLessonProgress(lessonId: String, mistakes: Int, uid: String) {}
    func loadLessonRecords(uid: String) async throws -> [LessonRecord] { [] }
    func deleteAll(uid: String) async throws { try await Task.sleep(for: .seconds(1)) }
}
#endif

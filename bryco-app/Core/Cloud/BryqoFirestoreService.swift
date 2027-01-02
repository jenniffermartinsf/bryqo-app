import BryqoDomain
import FirebaseFirestore
import Foundation

/// The backup in Firestore, in the `users/{uid}` document the Android app also uses.
final class BryqoFirestoreService: UserCloudStore {
    private let db = Firestore.firestore()

    func load(uid: String) async -> CloudLoadResult {
        do {
            // Only the server's answer counts: joining with an old copy would send old data back.
            let snapshot = try await document(uid).getDocument(source: .server)
            guard snapshot.exists, let data = snapshot.data() else { return .notFound }
            return .found(
                UserDocument.decode(data.mapValues(Self.fromFirestore), in: .current),
                photo: data[UserDocument.photoField] as? Data
            )
        } catch {
            // Offline, timeout, permission: we don't know what is there.
            return .unavailable
        }
    }

    func saveReconciled(_ backup: CloudBackup, uid: String) {
        let state = UserDocument.encode(backup.state, in: .current, now: .now)
        write(state.merging(UserDocument.encodeReviews(backup.reviews)) { $1 }, uid: uid)
        // On their own: if the published rules don't accept one of these fields yet, the rest of
        // the backup still goes through.
        if !backup.mastery.isEmpty { saveMastery(backup.mastery, uid: uid) }
        if !backup.solvedChallengeIds.isEmpty { saveSolvedChallenges(backup.solvedChallengeIds, uid: uid) }
    }

    func save(_ state: UserState, uid: String) {
        write(UserDocument.encode(state, in: .current, now: .now), uid: uid)
    }

    func saveReviews(_ reviews: [ReviewState], uid: String) {
        write(UserDocument.encodeReviews(reviews), uid: uid)
    }

    func saveMastery(_ mastery: [String: MasteryLevel], uid: String) {
        write(UserDocument.encodeMastery(mastery), uid: uid)
    }

    func saveSolvedChallenges(_ ids: Set<String>, uid: String) {
        write(UserDocument.encodeSolvedChallenges(ids), uid: uid)
    }

    func deleteReviews(uid: String) {
        write(["reviews": FieldValue.delete()], uid: uid)
    }

    /// In the same document: deleting the account, here or on Android, takes the photo with it.
    func savePhoto(_ photo: Data?, uid: String) async -> Bool {
        if let photo, photo.count > UserDocument.maxPhotoBytes { return false }
        let document = document(uid)
        do {
            try await Self.withDeadline {
                try await document.setData([UserDocument.photoField: photo ?? FieldValue.delete()], merge: true)
            }
            return true
        } catch {
            return false
        }
    }

    func saveLessonProgress(lessonId: String, mistakes: Int, uid: String) {
        lessons(uid).document(lessonId)
            .setData(["completedAt": Date.now, "mistakes": min(max(mistakes, 0), 1000)], completion: nil)
    }

    func loadLessonRecords(uid: String) async throws -> [LessonRecord] {
        let lessons = lessons(uid)
        return try await Self.withDeadline {
            try await lessons.getDocuments(source: .server).documents.map {
                LessonRecord(
                    lessonId: $0.documentID,
                    completedAt: ($0.get("completedAt") as? Timestamp)?.dateValue(),
                    mistakes: ($0.get("mistakes") as? NSNumber)?.intValue ?? 0
                )
            }
        }
    }

    func deleteAll(uid: String) async throws {
        let (db, document, lessons) = (db, document(uid), lessons(uid))
        try await Self.withDeadline {
            // Deleting the document doesn't delete what is under it.
            let references = try await lessons.getDocuments(source: .server).documents.map(\.reference)
            for start in stride(from: 0, to: references.count, by: Self.maxBatchWrites) {
                let batch = db.batch()
                references[start..<min(start + Self.maxBatchWrites, references.count)].forEach { batch.deleteDocument($0) }
                try await batch.commit()
            }
            try await document.delete()
        }
    }

    private static let maxBatchWrites = 500

    /// Offline, Firestore waits for the connection forever: past this time, it counts as a failure.
    private static func withDeadline<Value: Sendable>(
        _ operation: @escaping @MainActor () async throws -> Value
    ) async throws -> Value {
        var timer: Task<Void, Never>?
        defer { timer?.cancel() }
        return try await OneShotContinuation<Value>.run { callback in
            Task {
                do {
                    callback.resume(with: .success(try await operation()))
                } catch {
                    callback.resume(with: .failure(error))
                }
            }
            timer = Task {
                guard (try? await Task.sleep(for: .seconds(30))) != nil else { return }
                callback.resume(with: .failure(URLError(.timedOut)))
            }
        }
    }

    private func lessons(_ uid: String) -> CollectionReference { document(uid).collection("lessonProgress") }

    private func document(_ uid: String) -> DocumentReference { db.collection("users").document(uid) }

    private func write(_ fields: [String: Any], uid: String) {
        document(uid).setData(fields, merge: true, completion: nil)
    }

    /// Firestore takes a `Date` but gives back a `Timestamp`, also inside maps.
    private static func fromFirestore(_ value: Any) -> Any {
        switch value {
        case let timestamp as Timestamp: timestamp.dateValue()
        case let map as [String: Any]: map.mapValues(fromFirestore)
        default: value
        }
    }
}

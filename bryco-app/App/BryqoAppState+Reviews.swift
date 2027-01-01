import BryqoDomain
import Foundation
import SwiftData

/// Spaced repetition: one SwiftData row per lesson, scheduled by SM-2.
extension BryqoAppState {
    /// Reviews whose date has arrived, most overdue first. Filtering and sorting run in the store.
    static func dueReviewsDescriptor(at date: Date) -> FetchDescriptor<LessonReview> {
        FetchDescriptor(
            predicate: #Predicate { $0.nextReviewAt <= date },
            sortBy: [SortDescriptor(\.nextReviewAt)]
        )
    }

    /// Lessons whose next review date has arrived, most overdue first.
    func dueReviews() -> [Lesson] {
        _ = reviewsRevision
        return fetchReviews(Self.dueReviewsDescriptor(at: now())).compactMap { lesson(for: $0.lessonId) }
    }

    /// Counted in the store, without loading the rows.
    var dueReviewCount: Int {
        _ = reviewsRevision
        do {
            return try modelContext.fetchCount(Self.dueReviewsDescriptor(at: now()))
        } catch {
            reportPersistenceError(error, "count_due_reviews")
            return 0
        }
    }

    /// The review row for one lesson, if it has entered spaced repetition.
    func review(for lessonId: String) -> LessonReview? {
        var descriptor = FetchDescriptor<LessonReview>(predicate: #Predicate { $0.lessonId == lessonId })
        descriptor.fetchLimit = 1
        return fetchReviews(descriptor).first
    }

    /// Updates the SM-2 schedule for a lesson after it is completed or reviewed:
    /// creates its row the first time, updates it afterwards.
    func scheduleReview(lessonId: String, mistakeCount: Int) {
        let existing = review(for: lessonId)
        let next = SM2Scheduler.schedule(
            quality: SM2Scheduler.quality(forMistakes: mistakeCount),
            for: lessonId,
            from: existing?.reviewState,
            now: now()
        )
        if let existing {
            existing.apply(next)
        } else {
            modelContext.insert(LessonReview(next))
        }
        reviewsChanged()
        if let uid = cloudUIDForWrites { cloudStore.saveReviews([next], uid: uid) }
    }

    /// Deletes every review row. Completed lessons and XP stay; lessons simply leave the review queue.
    func resetReviews() {
        do {
            try modelContext.delete(model: LessonReview.self)
        } catch {
            reportPersistenceError(error, "delete_reviews")
        }
        reviewsChanged()
        saveContext(operation: "delete_reviews")
        if let uid = cloudUIDForWrites { cloudStore.deleteReviews(uid: uid) }
    }

    /// Call after editing review rows directly, so views reading review counts refresh.
    func reviewsChanged() {
        reviewsRevision += 1
        mirrorToWidget()
    }

    func fetchReviews(_ descriptor: FetchDescriptor<LessonReview>) -> [LessonReview] {
        do {
            return try modelContext.fetch(descriptor)
        } catch {
            reportPersistenceError(error, "fetch_reviews")
            return []
        }
    }
}

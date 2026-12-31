import BryqoDomain
import Foundation
import SwiftData

/// The current store. Days became ISO days (`2026-12-14`), with the study history behind the
/// streak, and the practice (answers, mastery, challenges and trainings) got its own tables.
enum BryqoSchemaV7: VersionedSchema {
    static let versionIdentifier = Schema.Version(7, 0, 0)
    static var models: [any PersistentModel.Type] {
        [
            BryqoSchemaV7.PersistedUserState.self, BryqoSchemaV6.LessonReview.self,
            BryqoSchemaV7.PracticeAnswerRecord.self, BryqoSchemaV7.ConceptMastery.self,
            BryqoSchemaV7.ChallengeRecord.self, BryqoSchemaV7.TrainingDay.self,
        ]
    }

    @Model final class PersistedUserState {
        var completedLessonIds: [String] = []
        var xp: Int = 0
        var streakDays: Int = 0
        var earnedMaterials: [String] = []
        var hearts: Int = 5
        var heartsUpdatedAt: Date = Date(timeIntervalSince1970: 0)
        /// The last day with study, as an ISO day.
        var lastActivityDay: String?
        /// Every day with study, as ISO days.
        var activityDays: [String] = []
        /// XP of each ISO day, as JSON.
        var xpByDay: Data = Data()
        var earnedAchievementIds: [String] = []
        var perfectLessonCount: Int = 0
        var streakFreezeCount: Int = 1
        var dailyMinutesStudied: Int = 0
        var dailyXpEarned: Int = 0
        var displayName: String?
        var experience: String?
        var goal: String?
        var dailyGoalMinutes: Int = 10
        var accountCreatedDate: Date = Date(timeIntervalSince1970: 0)

        init() {}
    }

    @Model final class PracticeAnswerRecord {
        #Index<PracticeAnswerRecord>([\.lessonId], [\.answeredAt])

        var questionId: String
        var lessonId: String
        var level: Int
        var isCorrect: Bool
        var answeredAt: Date

        init(_ answer: PracticeAnswer) {
            questionId = answer.questionId
            lessonId = answer.lessonId
            level = answer.level.rawValue
            isCorrect = answer.isCorrect
            answeredAt = answer.answeredAt
        }
    }

    /// How firm a lesson's concept is.
    @Model final class ConceptMastery {
        #Unique<ConceptMastery>([\.lessonId])

        var lessonId: String
        var level: Int

        init(lessonId: String, level: MasteryLevel) {
            self.lessonId = lessonId
            self.level = level.rawValue
        }
    }

    @Model final class ChallengeRecord {
        #Unique<ChallengeRecord>([\.challengeId])

        var challengeId: String
        var failures: Int
        var solvedAt: Date?
        var revealedAt: Date?

        init(_ progress: ChallengeProgress) {
            challengeId = progress.challengeId
            failures = progress.failures
            solvedAt = progress.solvedAt
            revealedAt = progress.revealedAt
        }

        var progress: ChallengeProgress {
            ChallengeProgress(challengeId: challengeId, failures: failures, solvedAt: solvedAt, revealedAt: revealedAt)
        }

        func apply(_ progress: ChallengeProgress) {
            failures = progress.failures
            solvedAt = progress.solvedAt
            revealedAt = progress.revealedAt
        }
    }

    /// Trainings finished on an ISO day.
    @Model final class TrainingDay {
        #Unique<TrainingDay>([\.day])

        var day: String
        var count: Int

        init(day: CalendarDay, count: Int) {
            self.day = day.iso
            self.count = count
        }
    }
}

typealias CurrentBryqoSchema = BryqoSchemaV7
typealias PersistedUserState = BryqoSchemaV7.PersistedUserState
typealias LessonReview = BryqoSchemaV6.LessonReview
typealias PracticeAnswerRecord = BryqoSchemaV7.PracticeAnswerRecord
typealias ConceptMastery = BryqoSchemaV7.ConceptMastery
typealias ChallengeRecord = BryqoSchemaV7.ChallengeRecord
typealias TrainingDay = BryqoSchemaV7.TrainingDay

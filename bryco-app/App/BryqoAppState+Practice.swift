import BryqoDomain
import Foundation
import SwiftData

/// Training, concept reviews and the workshop's challenges. Each answer is saved as it's given, so
/// leaving halfway loses nothing.
extension BryqoAppState {
    // MARK: - Questions

    var trainingStatus: TrainingStatus {
        TrainingStatus(
            questions: content.loadedQuestions, completedLessonIds: progress.completedLessonIds,
            completedToday: trainingsToday
        )
    }

    var trainingsToday: Int {
        _ = practiceRevision
        return trainingDay()?.count ?? 0
    }

    /// Four questions and the workshop's next open challenge; without a challenge, one more question.
    func makeTraining() async -> Training {
        let questions = await content.questions()
        _ = await content.challenges()
        let interviewUnits = content.units.filter { PracticeSelector.interviewUnitIds.contains($0.id) }
        let context = PracticeContext(
            completedLessonIds: progress.completedLessonIds,
            dueLessonIds: dueReviews().map(\.id),
            mastery: mastery,
            answers: rows(PracticeAnswerRecord.self).compactMap(\.answer),
            goal: profile.flatMap { LearningGoal(rawValue: $0.goal) },
            interviewLessonIds: Set(interviewUnits.flatMap(\.lessons).map(\.id))
        )
        var random = SystemRandomNumberGenerator()
        return Training(questions: questions, context: context, challenge: workshop.next, using: &random)
    }

    func makeReview(of lesson: Lesson) async -> [PracticeQuestion] {
        let questions = await content.questions()
        var random = SystemRandomNumberGenerator()
        return PracticeSelector.review(
            from: questions, lessonId: lesson.id, answers: answers(about: lesson.id), using: &random
        )
        .map { $0.shufflingOptions(using: &random) }
    }

    /// - Returns: the level this answer has just made firm, if any.
    @discardableResult
    func recordAnswer(to question: PracticeQuestion, isCorrect: Bool) -> MasteryLevel? {
        modelContext.insert(PracticeAnswerRecord(PracticeAnswer(
            questionId: question.id, lessonId: question.lessonId, level: question.level,
            isCorrect: isCorrect, answeredAt: now()
        )))
        defer {
            practiceRevision += 1
            saveContext(operation: "save_answer")
        }
        let lessonId = question.lessonId
        guard let reached = MasteryRules.levelReached(answers(about: lessonId), in: .current) else { return nil }
        // What came from the cloud may already be higher: mastery never goes down.
        if let current = mastery[lessonId], current >= reached { return nil }
        if let row = rows(ConceptMastery.self, where: #Predicate { $0.lessonId == lessonId }).first {
            row.level = reached.rawValue
        } else {
            modelContext.insert(ConceptMastery(lessonId: lessonId, level: reached))
        }
        if let uid = cloudUIDForWrites { cloudStore.saveMastery(mastery, uid: uid) }
        return reached
    }

    private func answers(about lessonId: String) -> [PracticeAnswer] {
        rows(PracticeAnswerRecord.self, where: #Predicate { $0.lessonId == lessonId }).compactMap(\.answer)
    }

    // MARK: - Training

    struct TrainingResult: Equatable {
        let xp: Int
        /// The first trainings of the day give XP; this one came after them.
        let isPastDailyReward: Bool
    }

    /// Counts for the streak even with no right answer, and never costs hearts.
    @discardableResult
    func completeTraining(correctCount: Int) -> TrainingResult {
        let number: Int
        if let day = trainingDay() {
            day.count += 1
            number = day.count
        } else {
            modelContext.insert(TrainingDay(day: today, count: 1))
            number = 1
        }
        practiceRevision += 1
        let xp = GamificationRules.trainingXp(correctCount: correctCount, trainingNumber: number)
        completePractice(xp: xp)
        return TrainingResult(xp: xp, isPastDailyReward: number > GamificationRules.rewardedTrainingsPerDay)
    }

    private func trainingDay() -> TrainingDay? {
        let day = today.iso
        return rows(TrainingDay.self, where: #Predicate { $0.day == day }).first
    }

    private func completePractice(xp: Int) {
        let outcome = GamificationRules.completePractice(progress, xp: xp, today: today)
        progress = outcome.progress
        celebrate(outcome.streakMilestone)
        save()
        studiedToday()
    }

    // MARK: - Workshop

    /// Empty until the content's challenges are loaded.
    var workshop: Workshop {
        Workshop(
            challenges: content.loadedChallenges, units: content.units, user: userState,
            progress: challengeProgress, today: today, timeZone: .current
        )
    }

    var challengeProgress: [String: ChallengeProgress] {
        _ = practiceRevision
        return Dictionary(rows(ChallengeRecord.self).map { ($0.challengeId, $0.progress) }) { $1 }
    }

    /// A run that didn't pass. Trying is free: it only brings the hint and the solution closer.
    func failChallenge(_ id: String) -> ChallengeProgress {
        updateChallenge(id) { $0.fail() }
    }

    func revealChallenge(_ id: String) {
        updateChallenge(id) { $0.reveal(at: now()) }
    }

    /// - Returns: the XP earned, or `nil` when the solution was seen today and the challenge comes
    ///   back tomorrow.
    func solveChallenge(_ id: String) -> Int? {
        var xp: Int?
        updateChallenge(id) { xp = $0.solve(at: now(), in: .current) }
        guard let xp else { return nil }
        completePractice(xp: xp)
        if let uid = cloudUIDForWrites {
            cloudStore.saveSolvedChallenges(Set(challengeProgress.values.filter(\.isSolved).map(\.challengeId)), uid: uid)
        }
        return xp
    }

    @discardableResult
    private func updateChallenge(_ id: String, _ change: (inout ChallengeProgress) -> Void) -> ChallengeProgress {
        let row = rows(ChallengeRecord.self, where: #Predicate { $0.challengeId == id }).first
        var progress = row?.progress ?? ChallengeProgress(challengeId: id)
        change(&progress)
        if let row { row.apply(progress) } else { modelContext.insert(ChallengeRecord(progress)) }
        practiceRevision += 1
        saveContext(operation: "save_challenge")
        return progress
    }
}

private extension PracticeAnswerRecord {
    /// `nil` for a level this version doesn't know.
    var answer: PracticeAnswer? {
        MasteryLevel(rawValue: level).map {
            PracticeAnswer(questionId: questionId, lessonId: lessonId, level: $0, isCorrect: isCorrect, answeredAt: answeredAt)
        }
    }
}

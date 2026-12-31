import BryqoDomain
import Foundation
import SwiftData
import Testing
@testable import bryco_app

/// The daily training and the review of a concept, from the first question to what gets saved.
@MainActor
@Suite("Practice", .tags(.gamification))
struct PracticeModelTests {
    private let clock = TestClock()
    private let state: BryqoAppState
    private let lesson = BryqoContent.logicaUnit.lessons[0]

    init() {
        let clock = clock
        state = BryqoAppState(inMemory: true, now: { clock.now })
        state.completeOnboarding(displayName: "Ana", experience: .neverCoded, goal: .solidFoundation, dailyGoal: .regular)
    }

    /// Answers what is on screen, right or wrong, and moves on.
    private func answer(_ model: PracticeModel, correctly: Bool = true) throws {
        let exercise = model.session.question.exercise
        let option = try #require(exercise.options.first { exercise.correctOptionIds.contains($0.id) == correctly })
        model.select(option)
        model.verify()
        model.advance()
    }

    private func outcome(_ model: PracticeModel) throws -> PracticeOutcome {
        guard case .done(let outcome) = model.phase else { throw Unfinished() }
        return outcome
    }

    private struct Unfinished: Error {}

    @Test("Before the first lesson there is nothing to train")
    func needsLesson() async {
        _ = await state.content.questions()
        #expect(state.trainingStatus == .needsLesson)

        let model = PracticeModel(appState: state, kind: .training)
        await model.start()

        #expect(model.phase == .noQuestions)
    }

    @Test("With no challenge open, a training is five questions; it gives XP and a day of streak, and takes no heart")
    func training() async throws {
        state.completeLesson(lesson)
        clock.advance(days: 1)
        let xp = state.progress.xp
        let hearts = state.progress.hearts
        let model = PracticeModel(appState: state, kind: .training)
        await model.start()
        #expect(model.stepCount == 5)

        try answer(model, correctly: false)
        #expect(model.session.mistakeCount == 1)
        for _ in 0..<4 { try answer(model) }

        let outcome = try outcome(model)
        #expect(outcome.correctCount == 4)
        #expect(outcome.xp == 12)
        #expect(outcome.streakDays == 2)
        #expect(state.progress.xp == xp + 12)
        #expect(state.progress.hearts == hearts)
        #expect(state.trainingStatus == .ready(completedToday: 1))
    }

    @Test("An open challenge comes after four questions, and skipping it still finishes the training")
    func trainingWithChallenge() async throws {
        BryqoContent.logicaUnit.lessons.prefix(2).forEach { state.completeLesson($0) }
        let model = PracticeModel(appState: state, kind: .training)
        await model.start()
        #expect(model.session.questions.count == 4)
        #expect(model.stepCount == 5)

        for _ in 0..<4 { try answer(model) }
        #expect(model.phase == .challenge("par-ou-impar"))
        #expect(state.trainingsToday == 0)

        model.finishChallenge(isSolved: false, xp: 0)
        model.finishChallenge(isSolved: false, xp: 0)
        #expect(try outcome(model).xp == 12)
        #expect(state.trainingsToday == 1)
    }

    @Test("Only the first four trainings of a day give XP")
    func dailyLimit() {
        #expect((0..<5).map { _ in state.completeTraining(correctCount: 5).xp } == [15, 15, 15, 15, 0])
        clock.advance(days: 1)
        #expect(state.completeTraining(correctCount: 5).xp == 15)
    }

    @Test("A level becomes firm on the second day of right answers, and says so once")
    func mastery() async throws {
        let question = try #require(await state.content.questions().first { $0.level == .understand })
        #expect(state.recordAnswer(to: question, isCorrect: true) == nil)
        #expect(state.recordAnswer(to: question, isCorrect: true) == nil)
        clock.advance(days: 1)
        #expect(state.recordAnswer(to: question, isCorrect: true) == .understand)
        #expect(state.recordAnswer(to: question, isCorrect: true) == nil)
        #expect(state.mastery == [question.lessonId: .understand])
    }

    @Test("Mastery that came from the cloud never goes down")
    func masteryNeverFalls() async throws {
        let question = try #require(await state.content.questions().first { $0.level == .understand })
        state.modelContext.insert(ConceptMastery(lessonId: question.lessonId, level: .interview))
        for _ in 0..<3 {
            #expect(state.recordAnswer(to: question, isCorrect: true) == nil)
            clock.advance(days: 1)
        }
        #expect(state.mastery[question.lessonId] == .interview)
    }

    @Test("A review asks about its lesson only, reschedules it and leaves the streak alone")
    func review() async throws {
        state.completeLesson(lesson)
        clock.advance(days: 1)
        let xp = state.progress.xp
        let model = PracticeModel(appState: state, kind: .review(lesson))
        await model.start()
        #expect(model.session.questions.count == 4)
        #expect(model.session.questions.allSatisfy { $0.lessonId == lesson.id })

        for _ in 0..<4 { try answer(model) }

        let outcome = try outcome(model)
        #expect(outcome.xp == 5)
        #expect(outcome.reviewedLesson == lesson)
        #expect(outcome.streakDays == nil)
        #expect(state.progress.xp == xp + 5)
        #expect(state.progress.streakDays == 1)
        #expect(state.review(for: lesson.id)?.repetitions == 2)
    }

    @Test("A review with a mistake gives no XP")
    func reviewWithMistake() async throws {
        state.completeLesson(lesson)
        let model = PracticeModel(appState: state, kind: .review(lesson))
        await model.start()
        try answer(model, correctly: false)
        for _ in 0..<3 { try answer(model) }
        #expect(try outcome(model).xp == 0)
    }

    @Test("A lesson with no questions is reviewed by reading it")
    func reviewWithoutQuestions() async {
        let model = PracticeModel(appState: state, kind: .review(LessonFixtures.standardLesson()))
        await model.start()
        #expect(model.phase == .noQuestions)
    }
}

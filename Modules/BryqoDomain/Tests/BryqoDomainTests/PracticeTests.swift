import Foundation
import Testing
@testable import BryqoDomain

@Suite("Mastery rules")
struct MasteryRulesTests {
    private func answers(_ level: MasteryLevel, _ times: [Date], correct: Bool = true) -> [PracticeAnswer] {
        times.map { PracticeAnswer(questionId: "q", lessonId: "l1", level: level, isCorrect: correct, answeredAt: $0) }
    }

    private func reached(_ answers: [PracticeAnswer]) -> MasteryLevel? {
        MasteryRules.levelReached(answers, in: saoPaulo)
    }

    private var understood: [PracticeAnswer] {
        answers(.understand, [at("2026-12-20", 10), at("2026-12-20", 10, 1), at("2026-12-21", 10)])
    }

    @Test("Three right answers on two days make a level firm")
    func firm() {
        #expect(reached(understood) == .understand)
    }

    @Test("One day alone, or a wrong answer, isn't enough")
    func notEnough() {
        #expect(reached(answers(.understand, [at("2026-12-20", 10), at("2026-12-20", 11), at("2026-12-20", 23, 59)])) == nil)
        #expect(reached(understood.prefix(2) + answers(.understand, [at("2026-12-21", 10)], correct: false)) == nil)
    }

    @Test("The day is the one of the person, not of UTC")
    func personDay() {
        // 11 pm and 1 am in São Paulo are the same day in UTC.
        let times = [at("2026-12-20", 23), at("2026-12-20", 23, 10), at("2026-12-21", 1)]
        #expect(reached(answers(.understand, times)) == .understand)
    }

    @Test("Levels become firm in order")
    func order() {
        let applied = answers(.apply, [at("2026-12-20", 10), at("2026-12-21", 10), at("2026-12-22", 10)])
        #expect(reached(applied) == nil)
        #expect(reached(understood + applied) == .apply)
    }

    @Test("Merging keeps the highest level of each side")
    func merging() {
        let merged = MasteryRules.merge(["l1": .apply, "l2": .understand], ["l1": .understand, "l3": .interview])
        #expect(merged == ["l1": .apply, "l2": .understand, "l3": .interview])
    }
}

@Suite("Practice selector")
struct PracticeSelectorTests {
    private let questions = TestContent.questions

    private func training(_ context: PracticeContext, seed: UInt64 = 1) -> [PracticeQuestion] {
        var random = SeededGenerator(seed: seed)
        return PracticeSelector.training(from: questions, context: context, using: &random)
    }

    private func review(_ lessonId: String, _ answers: [PracticeAnswer] = []) -> [String] {
        var random = SeededGenerator(seed: 1)
        return PracticeSelector.review(from: questions, lessonId: lessonId, answers: answers, using: &random).map(\.id)
    }

    private func answer(_ id: String, correct: Bool = true) -> PracticeAnswer {
        let question = questions.first { $0.id == id }!
        return PracticeAnswer(questionId: id, lessonId: question.lessonId, level: question.level,
                              isCorrect: correct, answeredAt: at("2026-12-22", 9))
    }

    @Test("Only finished lessons are asked about")
    func finishedOnly() {
        let picked = training(PracticeContext(completedLessonIds: ["l1"]))
        #expect(picked.count == 5)
        #expect(picked.allSatisfy { $0.lessonId == "l1" })
        #expect(training(PracticeContext(completedLessonIds: [])).isEmpty)
    }

    @Test("At most two questions per lesson when there are others", arguments: 0..<20)
    func perLesson(seed: UInt64) {
        let picked = training(PracticeContext(completedLessonIds: ["l1", "l2", "l3"]), seed: seed)
        #expect(Set(picked).count == 5)
        #expect(Dictionary(grouping: picked, by: \.lessonId).values.allSatisfy { $0.count <= 2 })
    }

    @Test("Due lessons come first, then the least firm", arguments: 0..<20)
    func ranking(seed: UInt64) {
        let context = PracticeContext(
            completedLessonIds: ["l1", "l2", "l3"], dueLessonIds: ["l3"], mastery: ["l1": .apply]
        )
        let count = Dictionary(grouping: training(context, seed: seed), by: \.lessonId).mapValues(\.count)
        #expect(count == ["l3": 2, "l2": 2, "l1": 1])
    }

    @Test("Nothing repeats before the new questions run out", arguments: 0..<20)
    func newFirst(seed: UInt64) {
        let answered = ["l1-1", "l1-2", "l1-3"]
        let context = PracticeContext(completedLessonIds: ["l1", "l2"], answers: answered.map { answer($0) })
        #expect(Set(answered).isDisjoint(with: training(context, seed: seed).map(\.id)))
    }

    @Test("When all were seen, the missed ones return first", arguments: 0..<20)
    func missedFirst(seed: UInt64) {
        let missed: Set = ["l1-5", "l2-4"]
        let seen = questions.filter { ["l1", "l2"].contains($0.lessonId) }
        let context = PracticeContext(
            completedLessonIds: ["l1", "l2"], answers: seen.map { answer($0.id, correct: !missed.contains($0.id)) }
        )
        #expect(missed.isSubset(of: training(context, seed: seed).map(\.id)))
    }

    @Test("Interviews prefer their units and the hardest questions", arguments: 0..<20)
    func interviews(seed: UInt64) {
        let context = PracticeContext(
            completedLessonIds: ["l1", "l2", "l3"], goal: .interviews, interviewLessonIds: ["l2", "l3"]
        )
        let picked = training(context, seed: seed)
        #expect(picked.count { $0.lessonId == "l1" } == 1)
        #expect(picked.count { $0.level == .interview } == 3)
    }

    @Test("Filling gaps prefers the lessons with more mistakes", arguments: 0..<20)
    func gaps(seed: UInt64) {
        let context = PracticeContext(
            completedLessonIds: ["l1", "l2", "l3"],
            answers: [answer("l3-1", correct: false), answer("l3-2", correct: false), answer("l2-1")],
            goal: .fillGaps
        )
        #expect(training(context, seed: seed).count { $0.lessonId == "l3" } == 2)
    }

    @Test("A review asks four questions about one lesson, new ones first")
    func reviewing() {
        let picked = review("l2", [answer("l2-1")])
        #expect(picked.first == "l2-2")
        #expect(picked.last == "l2-5")
        #expect(Set(picked) == ["l2-2", "l2-3", "l2-4", "l2-5"])
        #expect(review("none").isEmpty)
    }
}

@Suite("Training")
struct TrainingTests {
    private func training(challenge: Challenge?) -> Training {
        var random = SeededGenerator(seed: 1)
        return Training(questions: TestContent.questions, context: PracticeContext(completedLessonIds: ["l1", "l2"]),
                        challenge: challenge, using: &random)
    }

    @Test("Ends with a challenge or one more question")
    func size() {
        #expect(training(challenge: TestContent.challenge("c1")).questions.count == 4)
        #expect(training(challenge: nil).questions.count == 5)
    }

    @Test("True or false keeps its order; the others are shuffled")
    func shuffling() {
        var random = SeededGenerator(seed: 1)
        let options = (0..<20).map { ExerciseOption(id: "\($0)", text: "\($0)") }
        let exercise = Exercise(prompt: "", options: options, correctOptionIds: ["0"], explanation: "")
        func shuffled(_ kind: PracticeQuestion.Kind) -> [ExerciseOption] {
            PracticeQuestion(id: "q", lessonId: "l", level: .apply, kind: kind, exercise: exercise)
                .shufflingOptions(using: &random).exercise.options
        }
        #expect(shuffled(.trueFalse) == options)
        #expect(shuffled(.singleChoice) != options)
        #expect(Set(shuffled(.singleChoice)) == Set(options))
    }

    @Test("The card follows what can be trained")
    func status() {
        let questions = TestContent.questions
        #expect(TrainingStatus(questions: questions, completedLessonIds: [], completedToday: 0) == .needsLesson)
        #expect(TrainingStatus(questions: questions, completedLessonIds: ["l1"], completedToday: 1) == .ready(completedToday: 1))
        #expect(TrainingStatus(questions: [], completedLessonIds: ["l1"], completedToday: 0) == .unavailable)
    }
}

import BryqoDomain
import Foundation
import Testing
@testable import bryco_app

/// Stops broken questions before they reach the app.
@MainActor
@Suite("Question set")
struct QuestionSetTests {
    private let bundled = QuestionSet.bundled()
    private let lessonIds = LessonCatalog.bundled().units.flatMap(\.lessons).map(\.id)

    @Test("Every bundled question is valid and belongs to a lesson")
    func bundledQuestions() {
        #expect(bundled.questions.count == 425)
        #expect(bundled.droppedIds.isEmpty)
        #expect(Set(bundled.questions.map(\.lessonId)).isSubset(of: lessonIds))
    }

    @Test("Every lesson has two questions to understand, two to apply and one of interview")
    func questionsPerLesson() {
        let byLesson = Dictionary(grouping: bundled.questions, by: \.lessonId)
        for id in lessonIds {
            let levels = Dictionary(grouping: byLesson[id] ?? [], by: \.level).mapValues(\.count)
            #expect(levels == [.understand: 2, .apply: 2, .interview: 1], "\(id)")
        }
    }

    @Test("No bundled question repeats an option or lacks an explanation")
    func optionsAndExplanations() {
        for question in bundled.questions {
            let texts = question.exercise.options.map(\.text)
            #expect(Set(texts).count == texts.count, "\(question.id)")
            #expect(texts.count == (question.kind == .trueFalse ? 2 : 4), "\(question.id)")
            #expect(!question.exercise.explanation.isEmpty, "\(question.id)")
        }
    }

    @Test("Broken, unknown and repeated questions are dropped one by one")
    func droppedOneByOne() {
        func question(_ id: String, lessonId: String = "l1", level: String = "apply", kind: String = "singleChoice",
                      correct: [String] = ["a"]) -> QuestionDTO {
            QuestionDTO(id: id, lessonId: lessonId, level: level, kind: kind, exercise: ExerciseDTO(
                prompt: "p", options: [OptionDTO(id: "a", text: "A"), OptionDTO(id: "b", text: "B")],
                correctOptionIds: correct, explanation: "e"
            ))
        }
        let mapped = QuestionSet(QuestionsDTO(version: 1, questions: [
            question("ok"), question("ok"), question("level", level: "expert"), question("kind", kind: "hologram"),
            question("answer", correct: ["z"]), question("two", correct: ["a", "b"]), question("lesson", lessonId: "a/b"),
        ]))

        #expect(mapped.questions.map(\.id) == ["ok"])
        #expect(mapped.droppedIds == ["ok", "level", "kind", "answer", "two", "lesson"])
    }
}

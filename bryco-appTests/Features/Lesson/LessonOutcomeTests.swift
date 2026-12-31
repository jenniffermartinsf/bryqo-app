import BryqoDomain
import Testing
@testable import bryco_app

@MainActor
@Suite("Lesson outcome")
struct LessonOutcomeTests {
    private func outcome(mode: LessonMode = .learn, before: Set<String>, after: Set<String>) -> LessonOutcome {
        func work(_ completed: Set<String>) -> ValleyProject? {
            ValleyProject.containing(lessonId: "l2", units: TrailFixtures.units, completed: completed)
        }
        return LessonOutcome(
            lesson: TrailFixtures.units[0].lessons[1], mode: mode, xp: 15, correctCount: 1, streakDays: 1,
            before: work(before), after: work(after)
        )
    }

    @Test("A new lesson puts a piece in the valley")
    func builds() {
        let outcome = outcome(before: ["l1"], after: ["l1", "l2"])

        #expect(outcome.hasBuilt)
        #expect(outcome.message.hasPrefix("Novo bloco"))
    }

    @Test("Repeating or reviewing builds nothing, and the screen doesn't say it did", arguments: [LessonMode.learn, .review])
    func buildsNothing(mode: LessonMode) {
        let outcome = outcome(mode: mode, before: ["l1", "l2"], after: ["l1", "l2"])

        #expect(!outcome.hasBuilt)
        #expect(!outcome.message.contains("bloco"))
    }

    @Test("The river shows the steps done, the current one and the ones ahead")
    func stepStatuses() {
        let steps = [LessonFixtures.conceptStep(), LessonFixtures.conceptStep(), LessonFixtures.conceptStep()]
        let viewModel = LessonViewModel(lesson: LessonFixtures.lesson(steps: steps), initialHearts: 5)
        viewModel.advance()

        #expect(viewModel.stepStatuses == [.completed, .available, .locked])
    }
}

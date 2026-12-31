import BryqoDomain
import Foundation
import Testing
@testable import bryco_app

@Suite("Onboarding steps")
struct OnboardingStepsTests {
    private let today = CalendarDay(iso: "2026-12-22")!

    /// From the promise to `step`, answering everything on the way.
    private func flow(at step: OnboardingStep) -> OnboardingFlow {
        var flow = OnboardingFlow()
        while flow.step != step {
            switch flow.step {
            case .demo: flow.answerDemo(.equal)
            case .experience: flow.experience = .knowsBasics
            case .goal: flow.goal = .interviews
            case .obstacle: flow.obstacle = .forgets
            case .name: flow.name = "  Jenni  "
            case .dailyGoal: flow.dailyGoal = .serious
            default: break
            }
            flow.advance()
        }
        return flow
    }

    private func unit(_ id: String, lessons: Int, track: Track = .base) -> LearningUnit {
        LearningUnit(
            id: id, title: id, subtitle: "",
            lessons: (0..<lessons).map {
                Lesson(id: "\(id)\($0)", title: "", subtitle: "", estimatedMinutes: 4, xpReward: 20, materialReward: "", steps: [])
            },
            track: track
        )
    }

    @Test("A step that asks for something waits for the answer and says what is missing",
          arguments: [OnboardingStep.demo, .experience, .goal, .obstacle, .name])
    func waitsForAnswer(step: OnboardingStep) {
        var flow = flow(at: step)
        #expect(flow.missing != nil)
        flow.advance()
        #expect(flow.step == step)
    }

    @Test("A blank name is not a name")
    func blankName() {
        var flow = flow(at: .name)
        flow.name = "   "
        #expect(flow.missing != nil)
    }

    @Test("The name stops at what the cloud accepts")
    func nameLimit() {
        var flow = OnboardingFlow()
        flow.name = String(repeating: "a", count: 60)
        #expect(flow.name.count == 40)
    }

    @Test("Back returns one step, keeps the finished game and stops at the first")
    func back() {
        var flow = flow(at: .reveal)
        flow.goBack()
        #expect(flow.step == .demo)
        #expect(flow.missing == nil)
        for _ in 0..<3 { flow.goBack() }
        #expect(flow.step == .promise)
    }

    @Test("Skipping goes past the game, but the questions still have to be answered")
    func skip() {
        var flow = OnboardingFlow()
        flow.skipDemo()
        #expect(flow.step == .experience)
        #expect(flow.missing != nil)
    }

    @Test("The plan is the last step")
    func lastStep() {
        var flow = flow(at: .plan)
        #expect(flow.step.number == OnboardingStep.allCases.count)
        flow.advance()
        #expect(flow.step == .plan)
    }

    @Test("The game starts over after contradictory answers")
    func restart() {
        var flow = flow(at: .demo)
        for _ in 0..<6 { flow.answerDemo(.lower) }
        #expect(flow.demo.isContradictory)
        #expect(flow.missing != nil)
        flow.restartDemo()
        #expect(flow.demo.guess == 50)
    }

    @Test("The plan promises only the base, at the chosen pace")
    func plan() throws {
        let ai = Track(id: "ia", title: "IA", subtitle: "")
        let units = [unit("u", lessons: 35), unit("ai", lessons: 35, track: ai)]
        let plan = try #require(OnboardingFlow().plan(units: units, today: today))
        #expect(plan.lessonCount == 35)
        #expect(plan.finishText == "11 de janeiro")
    }

    @Test("Without a catalog there is no date")
    func planWithoutCatalog() {
        #expect(OnboardingFlow().plan(units: [], today: today) == nil)
    }

    @Test("The first of the month is an ordinal")
    func firstOfMonth() throws {
        let plan = OnboardingPlan(lessonCount: 1, finishDate: try #require(CalendarDay(iso: "2027-03-01")))
        #expect(plan.finishText == "1º de março")
    }

    @Test("Everything survives being saved and restored, in the middle of the game too",
          arguments: [OnboardingStep.demo, .plan])
    func survivesRestoring(step: OnboardingStep) throws {
        var saved = flow(at: step)
        saved.answerDemo(.higher)
        let restored = try JSONDecoder().decode(OnboardingFlow.self, from: JSONEncoder().encode(saved))
        #expect(restored == saved)
        #expect(restored.step == step)
    }

    @Test("Whoever signed in first finds the first name of the account already there", arguments: [
        ("Ana Maria Souza", "Ana"), (" Bia ", "Bia"), ("", ""), (nil, ""),
    ] as [(String?, String)])
    func suggestedName(accountName: String?, name: String) {
        #expect(OnboardingFlow(suggestedName: accountName).name == name)
    }
}

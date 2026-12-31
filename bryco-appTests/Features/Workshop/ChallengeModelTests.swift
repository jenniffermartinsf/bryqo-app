import BryqoDomain
import Foundation
import Testing
@testable import bryco_app

@MainActor
@Suite("Challenge")
struct ChallengeModelTests {
    private let clock = TestClock()
    private let state: BryqoAppState
    private let id = "par-ou-impar"

    init() {
        let clock = clock
        state = BryqoAppState(inMemory: true, now: { clock.now })
        state.completeOnboarding(displayName: "Ana", experience: .neverCoded, goal: .solidFoundation, dailyGoal: .regular)
        BryqoContent.logicaUnit.lessons.prefix(2).forEach { state.completeLesson($0) }
    }

    private func open(_ id: String? = nil) async -> ChallengeModel {
        let model = ChallengeModel(appState: state, challengeId: id ?? self.id)
        await model.open()
        return model
    }

    /// Goes from an empty code to the solution or, with the wrong rest, to a code that fails.
    private func build(_ model: ChallengeModel, rest: String = "0") {
        model.edit { code in
            code.add("se")
            code.choose(rest, line: 0, gap: 0)
            code.add("sim")
            code.add("nao")
        }
    }

    private func result(_ model: ChallengeModel) -> ChallengeResult? {
        if case .done(let result) = model.phase { result } else { nil }
    }

    @Test("The right code solves it, once for XP, and counts in the workshop")
    func solve() async {
        let xp = state.progress.xp
        let model = await open()
        build(model)
        await model.run()
        #expect(result(model)?.outcome == .solved)
        #expect(result(model)?.xp == 10)
        #expect(state.workshop.solvedCount == 1)

        let again = await open()
        #expect(again.workspace?.lines.isEmpty == true)
        build(again)
        await again.run()
        #expect(result(again)?.outcome == .solved)
        #expect(result(again)?.xp == 0)
        #expect(state.progress.xp == xp + 10)
    }

    @Test("Code that can't run yet isn't an attempt")
    func notReady() async {
        let model = await open()
        for _ in 0..<5 { await model.run() }
        #expect(model.runResult == .notReady(.emptyProgram, line: 0))
        #expect(model.problemLine == nil)
        #expect(!model.canSeeHint)

        model.edit { $0.add("se") }
        #expect(model.runResult == nil)
        await model.run()
        #expect(model.problemLine == 0)
    }

    @Test("Two failures bring the hint, four the solution; copying it waits for tomorrow")
    func helpAfterFailures() async {
        let model = await open()
        build(model, rest: "1")
        await model.run()
        #expect(!model.canSeeHint)
        await model.run()
        #expect(model.canSeeHint)
        model.reveal()
        #expect(model.phase == .building)
        await model.run()
        await model.run()
        #expect(model.canSeeSolution)
        model.reveal()
        #expect(result(model)?.outcome == .revealed)
        #expect(state.workshop.next?.id != id)

        let copy = await open()
        #expect(!copy.canSeeHint)
        build(copy)
        await copy.run()
        #expect(result(copy)?.outcome == .copied)
        #expect(state.workshop.solvedCount == 0)

        clock.advance(days: 1)
        let tomorrow = await open()
        build(tomorrow)
        await tomorrow.run()
        #expect(result(tomorrow)?.xp == 10)
    }

    @Test("Leaving keeps the code and the tray's order")
    func draft() async {
        let model = await open()
        build(model)
        let back = await open()
        #expect(back.workspace?.lines == model.workspace?.lines)
        #expect(back.tray == model.tray)
    }

    @Test("A closed challenge, or one that left the content, doesn't open", arguments: ["soma-da-lista", "sumiu"])
    func unavailable(id: String) async {
        #expect(await open(id).phase == .unavailable)
    }

    @Test("Every challenge's own solution passes and reads as a function")
    func solutions() async {
        for challenge in await state.content.challenges() {
            #expect(await ChallengeRunner.run(challenge, placed: challenge.solution) == .passed(caseCount: challenge.cases.count))
            #expect(Workspace(challenge: challenge, draft: challenge.solution).lines == challenge.solution)
        }
        let first = await state.content.challenges()[0]
        #expect(ChallengeResult(challenge: first, code: first.solution, outcome: .revealed, xp: 0).pseudocode == """
        função é_par(número):
            se número % 2 == 0:
                devolva verdadeiro
            devolva falso
        """)
    }

    @Test("Each problem explains itself", arguments: [
        (CodeProblem.outOfRange(size: 0, position: 0, isText: true), "O texto está vazio, e você pediu uma letra dele."),
        (.outOfRange(size: 3, position: -1, isText: false), "As posições começam em 0, e você pediu a posição -1."),
        (.outOfRange(size: 1, position: 1, isText: false), "A lista tem 1 item e você pediu o 2º."),
        (.outOfRange(size: 3, position: 3, isText: true), "O texto tem 3 letras e você pediu a 4ª."),
    ])
    func messages(problem: CodeProblem, message: String) {
        #expect(problem.message == message)
    }
}

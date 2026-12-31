import Foundation
import Testing
@testable import BryqoDomain

@Suite("Challenge runner")
struct ChallengeRunnerTests {
    private let challenge = TestContent.challenge("c")

    @Test("Any right program passes every case")
    func passes() async {
        #expect(await ChallengeRunner.run(challenge, placed: challenge.solution) == .passed(caseCount: 2))
        let another = [PlacedBlock("if", choices: ["<"]), PlacedBlock("b", indent: 1), PlacedBlock("a")]
        #expect(await ChallengeRunner.run(challenge, placed: another) == .passed(caseCount: 2))
    }

    @Test("Stops at the first case that fails")
    func wrong() async {
        #expect(await ChallengeRunner.run(challenge, placed: [PlacedBlock("b")]) == .wrong(challenge.cases[1], actual: .whole(2)))
    }

    @Test("Code that isn't ready doesn't run")
    func notReady() async {
        #expect(await ChallengeRunner.run(challenge, placed: []) == .notReady(.emptyProgram, line: 0))
        #expect(await ChallengeRunner.run(challenge, placed: [PlacedBlock("if"), PlacedBlock("a", indent: 1)])
            == .notReady(.emptyGap, line: 0))
    }

    @Test("A crash tells the case and the line")
    func crash() async {
        let broken = TestContent.challenge("c", extraBlocks: [CodeBlock(id: "c", text: "devolva c")])
        #expect(await ChallengeRunner.run(broken, placed: broken.solution.prefix(2) + [PlacedBlock("c")])
            == .crashed(broken.cases[0], .unknownName("c"), line: 2))
    }

    @Test("A function that never stops calling itself ends with an error")
    func endlessRecursion() async {
        let endless = TestContent.challenge("c", extraBlocks: [CodeBlock(id: "r", text: "devolva 1 + (2 * maior(a, b))")])
        #expect(await ChallengeRunner.run(endless, placed: [PlacedBlock("if", choices: ["<"]), PlacedBlock("r", indent: 1)])
            == .crashed(endless.cases[0], .tooManyCalls, line: 1))
    }

    @Test("The call and the gaps read as code")
    func formatting() {
        #expect(challenge.function.call(with: challenge.cases[0].arguments) == "maior(3, 8)")
        #expect(challenge.function.header == "função maior(a, b):")
        #expect(challenge.block("if")?.fill([">"]) == "se a > b:")
        #expect(challenge.block("if")?.fill([nil]) == "se a ___ b:")
    }
}

@Suite("Challenge progress and workshop")
struct WorkshopTests {
    private let now = at("2026-12-22", 10)
    private let today = day("2026-12-22")
    private let challenges = [
        TestContent.challenge("c1", "l1"), TestContent.challenge("c2", "l1"), TestContent.challenge("c3", "l1", "l2"),
    ]

    private func workshop(
        experience: Experience = .neverCoded, _ progress: ChallengeProgress..., on day: CalendarDay? = nil
    ) -> Workshop {
        let profile = OnboardingProfile(displayName: "Jenni", experience: experience.rawValue, goal: "",
                                        dailyGoalMinutes: 10, accountCreatedDate: now)
        return Workshop(
            challenges: challenges, units: TestContent.units,
            user: UserState(profile: profile, progress: UserProgress(completedLessonIds: ["l1"])),
            progress: Dictionary(uniqueKeysWithValues: progress.map { ($0.challengeId, $0) }),
            today: day ?? today, timeZone: saoPaulo
        )
    }

    @Test("A challenge opens with its lessons and says which ones are missing")
    func opening() {
        let items = workshop().items
        #expect(items.map(\.status) == [.open, .open, .locked])
        #expect(items.last?.missingLessonTitles == ["Lição l2"])
    }

    @Test("Who already knows the basics finds everything open")
    func experienced() {
        #expect(workshop(experience: .knowsBasics).items.allSatisfy { $0.status == .open })
    }

    @Test("Solving gives XP only once")
    func solving() {
        var progress = ChallengeProgress(challengeId: "c1")
        #expect(progress.solve(at: now, in: saoPaulo) == 10)
        #expect(progress.solve(at: now + 60, in: saoPaulo) == 0)
        #expect(progress.solvedAt == now)
        #expect(workshop(progress).solvedCount == 1)
        #expect(workshop(progress).next?.id == "c2")
    }

    @Test("Failing opens the hint and then the solution")
    func failing() {
        var progress = ChallengeProgress(challengeId: "c1")
        let seen = (1...4).map { _ in
            progress.fail()
            return [progress.canSeeHint, progress.canSeeSolution]
        }
        #expect(seen == [[false, false], [true, false], [true, false], [true, true]])
    }

    @Test("Who sees the solution tries again on another day, and then it's worth XP")
    func revealing() {
        var progress = ChallengeProgress(challengeId: "c1", failures: 4)
        progress.reveal(at: now)
        #expect(!progress.canSeeHint)
        #expect(workshop(progress).next?.id == "c2")
        #expect(workshop(progress).items[0].isResting)
        #expect(progress.solve(at: now + 60, in: saoPaulo) == nil)
        #expect(!progress.isSolved)

        #expect(workshop(progress, on: today.adding(days: 1)).next?.id == "c1")
        #expect(progress.solve(at: now + 86_400, in: saoPaulo) == 10)
    }
}

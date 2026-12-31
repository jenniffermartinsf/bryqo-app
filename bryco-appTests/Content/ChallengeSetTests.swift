import BryqoDomain
import Foundation
import Testing
@testable import bryco_app

extension Challenge: @retroactive CustomTestStringConvertible {
    public var testDescription: String { id }
}

/// Stops challenges that are broken, too easy or without a solution before they reach the app.
@MainActor
@Suite("Challenge set")
struct ChallengeSetTests {
    private nonisolated static let bundled = ChallengeSet.bundled()

    private func passes(_ challenge: Challenge, _ placed: [PlacedBlock]) async -> Bool {
        if case .passed = await ChallengeRunner.run(challenge, placed: placed) { true } else { false }
    }

    /// Every way to fill a block's gaps.
    private func fillings(_ block: CodeBlock) -> [[String?]] {
        block.gaps.reduce([[]]) { all, options in all.flatMap { filled in options.map { filled + [$0] } } }
    }

    @Test("Every bundled challenge is valid and belongs to lessons")
    func bundledChallenges() {
        let lessonIds = LessonCatalog.bundled().units.flatMap(\.lessons).map(\.id)

        #expect(Self.bundled.challenges.count == 40)
        #expect(Self.bundled.droppedIds.isEmpty)
        #expect(Set(Self.bundled.challenges.flatMap(\.lessonIds)).isSubset(of: lessonIds))
    }

    @Test("The reference solution passes in every case", arguments: bundled.challenges)
    func solutionPasses(challenge: Challenge) async {
        let result = await ChallengeRunner.run(challenge, placed: challenge.solution)
        #expect(result == .passed(caseCount: challenge.cases.count))
    }

    @Test("No challenge passes empty or with a single line", arguments: bundled.challenges)
    func notTooEasy(challenge: Challenge) async {
        #expect(await !passes(challenge, []))
        for block in challenge.blocks {
            for choices in fillings(block) {
                #expect(await !passes(challenge, [PlacedBlock(block.id, indent: 0, choices: choices)]), "\(block.id)")
            }
        }
    }

    @Test("Changing any gap of the solution breaks it", arguments: bundled.challenges)
    func everyGapMatters(challenge: Challenge) async throws {
        for (line, placed) in challenge.solution.enumerated() {
            let options = fillings(try #require(challenge.block(placed.blockId)))
            #expect(options.contains(placed.choices), "\(placed.blockId)")
            for choices in options where choices != placed.choices {
                var changed = challenge.solution
                changed[line] = PlacedBlock(placed.blockId, indent: placed.indent, choices: choices)
                #expect(await !passes(challenge, changed), "\(placed.blockId) \(choices)")
            }
        }
    }

    @Test("Every block reads as code with any choice", arguments: bundled.challenges)
    func everyBlockIsReadable(challenge: Challenge) async {
        let support = [CodeBlock(id: "support-if", text: "se verdadeiro:", gaps: []),
                       CodeBlock(id: "support-body", text: "devolva 0", gaps: [])]
        let lab = Challenge(
            id: challenge.id, title: challenge.title, level: challenge.level, topic: challenge.topic,
            lessonIds: challenge.lessonIds, statement: challenge.statement, function: challenge.function,
            blocks: challenge.blocks + support, cases: challenge.cases, solution: challenge.solution,
            hint: challenge.hint, explanation: challenge.explanation, python: challenge.python
        )
        for block in challenge.blocks {
            for choices in fillings(block) {
                var program: [PlacedBlock] = []
                if block.text.hasPrefix("senão") {
                    program += [PlacedBlock("support-if", indent: 0, choices: []),
                                PlacedBlock("support-body", indent: 1, choices: [])]
                }
                program.append(PlacedBlock(block.id, indent: 0, choices: choices))
                if block.text.hasSuffix(":") { program.append(PlacedBlock("support-body", indent: 1, choices: [])) }

                let result = await ChallengeRunner.run(lab, placed: program)
                if case .notReady = result { Issue.record("\(block.id): \(result)") }
            }
        }
    }

    @Test("Each challenge has enough cases, a block to discard and all the texts", arguments: bundled.challenges)
    func complete(challenge: Challenge) {
        let used = challenge.solution.map(\.blockId)
        #expect(challenge.cases.count >= 3)
        #expect(challenge.blocks.count > challenge.solution.count)
        #expect(Set(used).count == used.count)
        for text in [challenge.title, challenge.statement, challenge.hint, challenge.explanation, challenge.python] {
            #expect(!text.isEmpty)
        }
    }

    @Test("Dictionaries keep the order of the file, which is the one on screen")
    func dictionaryOrder() throws {
        let set = try ChallengeSet(json: challengesJSON(cases: #"[{"args": [{"z": 1, "a": 2.5, "m": null}], "expected": true}]"#))
        let testCase = try #require(set.challenges.first?.cases.first)

        #expect(testCase.expected == .bool(true))
        #expect(testCase.arguments == [.table(CodeTable([
            .init(key: .text("z"), value: .whole(1)),
            .init(key: .text("a"), value: .number(2.5)),
            .init(key: .text("m"), value: .nothing),
        ]))])
    }

    @Test("Broken challenges are dropped and reported", arguments: [
        #""id": "a/b""#, #""level": "expert""#, #""topic": "magic""#, #""lessonIds": []"#, #""params": []"#,
        #""blocks": [{"id": "a", "text": "devolva x", "gaps": [["x"]]}]"#,
        #""blocks": [{"id": "a", "text": "devolva ___", "gaps": [["x"]]}, {"id": "a", "text": "devolva 1"}]"#,
        #""solution": [{"block": "z"}]"#, #""solution": []"#, #""cases": []"#,
    ])
    func brokenChallenge(change: String) throws {
        let set = try ChallengeSet(json: challengesJSON(change: change))

        #expect(set.challenges.isEmpty)
        #expect(set.droppedIds.count == 1)
    }

    @Test("A repeated challenge is dropped")
    func repeated() throws {
        let set = try ChallengeSet(json: challengesJSON(copies: 2))

        #expect(set.challenges.map(\.id) == ["ok"])
        #expect(set.droppedIds == ["ok"])
    }

    /// A file with one valid challenge, or with one field changed.
    private func challengesJSON(
        change: String? = nil, copies: Int = 1, cases: String = #"[{"args": [1], "expected": 1}]"#
    ) -> Data {
        var fields = [
            #""id": "ok""#, #""title": "t""#, #""level": "base""#, #""topic": "lists""#, #""lessonIds": ["l1"]"#,
            #""statement": "s""#, #""function": "f""#, #""params": ["x"]"#,
            #""blocks": [{"id": "a", "text": "devolva ___", "gaps": [["x", "1"]]}]"#,
            #""solution": [{"block": "a", "choices": ["x"]}]"#, #""cases": "# + cases,
            #""hint": "h""#, #""explanation": "e""#, #""python": ["p"]"#,
        ]
        if let change {
            let name = change.prefix { $0 != ":" }
            fields.removeAll { $0.hasPrefix(name + ":") }
            fields.append(change)
        }
        let challenge = "{" + fields.joined(separator: ", ") + "}"
        let challenges = Array(repeating: challenge, count: copies).joined(separator: ", ")
        return Data(#"{"version": 1, "challenges": [\#(challenges)]}"#.utf8)
    }
}

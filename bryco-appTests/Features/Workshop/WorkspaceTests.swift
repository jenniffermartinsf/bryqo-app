import BryqoDomain
import Foundation
import Testing
@testable import bryco_app

@MainActor
@Suite("Workspace")
struct WorkspaceTests {
    private func workspace(_ ids: String..., extra: [CodeBlock] = []) -> Workspace {
        var workspace = Workspace(challenge: ChallengeFixtures.biggest(extra: extra))
        ids.forEach { workspace.add($0) }
        return workspace
    }

    private func shape(_ workspace: Workspace) -> [String] {
        workspace.lines.map { "\($0.blockId) \($0.indent)" }
    }

    @Test("Blocks enter with the indent the code asks for")
    func indent() {
        let code = workspace("if", "a", "b")
        #expect(shape(code) == ["if 0", "a 1", "b 0"])
        #expect(code.lines[0].choices == [nil])
    }

    @Test("A senão lines up with its se")
    func elseIndent() {
        let code = workspace("if", "set", "else", "a", extra: [
            CodeBlock(id: "else", text: "senão:"), CodeBlock(id: "set", text: "x = a"),
        ])
        #expect(shape(code) == ["if 0", "set 1", "else 0", "a 1"])
    }

    @Test("Each block is used once and enters after the selected line")
    func addAfterSelection() {
        var code = workspace("if", "a")
        code.select(0)
        code.add("sum")
        code.add("a")
        #expect(code.lines.map(\.blockId) == ["if", "sum", "a"])
        #expect(code.selected == 1)
    }

    @Test("The tools stop at the edges")
    func edges() {
        var code = workspace("if", "a")
        code.select(0)
        #expect(!code.canMove(by: -1))
        #expect(!code.canIndent(by: -1))
        code.move(by: 1)
        #expect(code.lines.map(\.blockId) == ["a", "if"])
        #expect(code.selected == 1)
        for _ in 0..<9 { code.indent(by: 1) }
        #expect(code.lines[1].indent == Workspace.maxIndent)
        code.remove()
        code.remove()
        #expect(code.lines.map(\.blockId) == ["a"])
        #expect(code.selected == nil)
    }

    @Test("Selecting again clears the selection")
    func toggleSelection() {
        var code = workspace("a")
        code.select(0)
        code.select(0)
        #expect(code.selected == nil)
        code.select(3)
        #expect(code.selected == nil)
    }

    @Test("A draft comes back, and one that no longer fits is dropped")
    func draft() {
        var code = workspace("if", "a")
        code.choose(">", line: 0, gap: 0)
        #expect(Workspace(challenge: code.challenge, draft: code.lines) == code)
        for stale in [PlacedBlock("gone"), PlacedBlock("if"), PlacedBlock("if", choices: ["!="])] {
            #expect(Workspace(challenge: code.challenge, draft: [stale]).lines.isEmpty)
        }
    }

    @Test("Long code wraps by word, without losing a character")
    func words() {
        let code = "total = total + \"dois  espaços\""
        let words = CodeHighlighter.pseudocode.words(code).map { String($0.characters) }
        #expect(words.joined().replacing("\u{00A0}", with: " ") == code)
        #expect(words.first == "total\u{00A0}")
    }
}

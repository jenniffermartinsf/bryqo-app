import Foundation
import Testing
@testable import BryqoDomain

@Suite("Interpreter")
struct InterpreterTests {
    private struct Stop: Equatable {
        let problem: CodeProblem
        let line: Int
        init(_ problem: CodeProblem, _ line: Int) { self.problem = problem; self.line = line }
    }

    /// Runs the body of `f(x)` and returns the result as the person would see it.
    private func run(_ code: String, _ x: CodeValue = .whole(0)) throws -> String {
        let lines = code.split(separator: "\n").map { line in
            ProgramLine(text: line.trimmingCharacters(in: .whitespaces), indent: line.prefix { $0 == " " }.count / 4)
        }
        let program = try ProgramParser(lines).parse()
        return try Interpreter(function: FunctionSignature(name: "f", parameters: ["x"]), program: program).run([x]).formatted
    }

    private func problem(_ code: String, _ x: CodeValue = .whole(0)) -> Stop? {
        do {
            _ = try run(code, x)
            return nil
        } catch {
            return (error as? CodeProblemError).map { Stop($0.problem, $0.line) }
        }
    }

    private func items(_ values: Int...) -> CodeValue { .items(values.map(CodeValue.whole)) }

    @Test("Expressions", arguments: [
        ("2 + 3 * 4", "14"), ("(2 + 3) * 4", "20"), ("10 - 3 - 2", "5"), ("10 / 2", "5"), ("7 / 2", "3.5"),
        ("inteiro(7 / 2)", "3"), ("7 % 3", "1"), ("-7 % 3", "2"), ("-(1 + 3)", "-4"), ("2 / 4 == 0.5", "verdadeiro"),
        // The right side is read only when it matters.
        ("falso e 1 / 0 == 1", "falso"), ("verdadeiro ou 1 / 0 == 1", "verdadeiro"),
        ("não 1 == 2 e 3 != 4", "verdadeiro"), ("falso e falso ou verdadeiro", "verdadeiro"),
        ("[1] + [2]", "[1, 2]"),
    ])
    func expressions(code: String, expected: String) throws {
        #expect(try run("devolva \(code)") == expected)
    }

    @Test("Conditions take the first branch that is true", arguments: [
        (9, "\"aprovado\""), (5, "\"recuperação\""), (1, "\"reprovado\""),
    ])
    func conditions(x: Int, expected: String) throws {
        let code = """
        se x >= 7:
            devolva "aprovado"
        senão se x >= 5:
            devolva "recuperação"
        senão:
            devolva "reprovado"
        """
        #expect(try run(code, .whole(x)) == expected)
    }

    @Test("Loops walk through lists, texts and keys")
    func loops() throws {
        #expect(try run("""
        total = 0
        para cada n em x:
            total = total + n
        devolva total
        """, items(1, 2, 3)) == "6")
        #expect(try run("""
        fim = ""
        para cada letra em x:
            fim = letra + fim
        devolva fim
        """, .text("belo")) == "\"oleb\"")
        #expect(try run("""
        vezes = {}
        para cada letra em "ana":
            se letra em vezes:
                vezes[letra] = vezes[letra] + 1
            senão:
                vezes[letra] = 1
        devolva vezes
        """) == "{\"a\": 2, \"n\": 1}")
    }

    @Test("Lists are shared, grow and shrink")
    func lists() throws {
        #expect(try run("""
        outra = x
        adicione 3 em outra
        x[0] = 9
        devolva outra
        """, items(1, 2)) == "[9, 2, 3]")
        #expect(try run("devolva [retire_último(x), retire_primeiro(x), x]", items(1, 2, 3)) == "[3, 1, [2]]")
        #expect(try run("devolva [1, [2]] == [1, [2]] e 2 em x", items(1, 2)) == "verdadeiro")
    }

    @Test("A function can call itself")
    func recursion() throws {
        #expect(try run("se x <= 1:\n    devolva 1\ndevolva x * f(x - 1)", .whole(5)) == "120")
    }

    @Test("Without devolva, nothing comes back")
    func nothing() throws {
        #expect(try run("a = 1") == "nada")
    }

    @Test("Code that never ends stops with an error")
    func endless() {
        #expect(problem("i = 0\nenquanto i < 5:\n    i = 0")?.problem == .notFinished)
        #expect(problem("para cada n em x:\n    adicione n em x", items(1))?.problem == .tooBig)
        #expect(problem("t = \"ab\"\nenquanto verdadeiro:\n    t = t + t") == Stop(.tooBig, 2))
        #expect(problem("n = 2\nenquanto verdadeiro:\n    n = n * n")?.problem == .tooBig)
    }

    @Test("A list inside itself never hangs or overflows")
    func selfContained() {
        #expect(problem("adicione x em x\ndevolva x", items())?.problem == .tooBig)
        #expect(problem("adicione x em x\ndevolva x == x", items())?.problem == .tooBig)
        let doubling = "para cada i em \"aaaaaaaaaaaaaaaaaa\":\n    x = [x, x]\ndevolva x"
        #expect(problem(doubling)?.problem == .notFinished)
    }

    @Test("Extreme whole numbers become an error, never a crash")
    func extremes() {
        let smallest = "(-9223372036854775807 - 1)"
        #expect(problem("devolva \(smallest) - 1") == Stop(.tooBig, 0))
        #expect(problem("devolva -\(smallest)") == Stop(.tooBig, 0))
        #expect(problem("devolva \(smallest) / -1") == nil)
        #expect(problem("devolva \(smallest) % -1") == nil)
    }

    @Test("Errors say what happened and where")
    func errors() {
        #expect(problem("a = 4\ndevolva x[a]", items(1, 2, 3)) == Stop(.outOfRange(size: 3, position: 4, isText: false), 1))
        #expect(problem("devolva x[-1]", .text("oi")) == Stop(.outOfRange(size: 2, position: -1, isText: true), 0))
        #expect(problem("retire_último(x)", items()) == Stop(.outOfRange(size: 0, position: 0, isText: false), 0))
        #expect(problem("total = total + 1") == Stop(.unknownName("total"), 0))
        #expect(problem("devolva {\"a\": 1}[\"b\"]") == Stop(.missingKey("\"b\""), 0))
        #expect(problem("devolva 1 / x") == Stop(.divisionByZero, 0))
        #expect(problem("devolva 1 % x") == Stop(.divisionByZero, 0))
        #expect(problem("devolva 1 + \"a\"") == Stop(.typeMismatch, 0))
        #expect(problem("se 1:\n    devolva 1") == Stop(.typeMismatch, 0))
        #expect(problem("devolva x[0.5]", items(1)) == Stop(.typeMismatch, 0))
        // An error in a condition points to it, not to the start of the `se`.
        #expect(problem("se x == 1:\n    devolva 1\nsenão se y == 1:\n    devolva 2") == Stop(.unknownName("y"), 2))
    }

    @Test("Assembly problems show up before running")
    func assembly() {
        #expect(problem("a = 1\nse a ___ 2:\n    devolva 1") == Stop(.emptyGap, 1))
        #expect(problem("se x == 1:\ndevolva 1") == Stop(.emptyBody, 0))
        #expect(problem("a = 1\nenquanto a < 3:") == Stop(.emptyBody, 1))
        #expect(problem("a = 1\n    devolva a") == Stop(.unexpectedIndent, 1))
        #expect(problem("se x == 1:\n        devolva 1") == Stop(.unexpectedIndent, 1))
        #expect(problem("senão:\n    devolva 1") == Stop(.elseWithoutIf, 0))
        #expect(problem("se x == 1:\n    a = 1\nsenão:\n    a = 2\nsenão:\n    a = 3") == Stop(.elseWithoutIf, 4))
        #expect(problem("") == Stop(.emptyProgram, 0))
    }

    @Test("Lines outside the language", arguments: [
        "devolva", "a = ", "1 = a", "se = 2", "a b", "devolva 1 $ 2", "devolva (1", "para n em x:",
    ])
    func unreadable(code: String) {
        #expect(problem(code) == Stop(.unreadable, 0))
    }
}

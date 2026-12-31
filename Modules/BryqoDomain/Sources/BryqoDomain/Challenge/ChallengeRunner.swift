/// Runs the assembled code against the challenge's cases and stops at the first one that fails.
public enum ChallengeRunner {
    public static func run(_ challenge: Challenge, placed: [PlacedBlock]) async -> RunResult {
        await DeepStack.run { runNow(challenge, placed: placed) }
    }

    private static func runNow(_ challenge: Challenge, placed: [PlacedBlock]) -> RunResult {
        let program: [Statement]
        do {
            program = try ProgramParser(challenge.program(placed)).parse()
        } catch {
            return .notReady(error.problem, line: error.line)
        }
        for testCase in challenge.cases {
            let interpreter = Interpreter(function: challenge.function, program: program)
            do {
                let actual = try interpreter.run(testCase.arguments)
                guard try interpreter.areEqual(actual, testCase.expected) else {
                    return .wrong(testCase, actual: actual)
                }
            } catch {
                return .crashed(testCase, error.problem, line: error.line)
            }
        }
        return .passed(caseCount: challenge.cases.count)
    }
}

public enum RunResult: Equatable, Sendable {
    case passed(caseCount: Int)
    /// The code can't run yet. It doesn't count as an attempt.
    case notReady(CodeProblem, line: Int)
    case wrong(TestCase, actual: CodeValue)
    /// It stopped in the middle of a case, at `line`.
    case crashed(TestCase, CodeProblem, line: Int)
}

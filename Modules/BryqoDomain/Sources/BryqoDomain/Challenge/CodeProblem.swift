/// Why the code didn't reach the end. The screen puts each case into words.
public enum CodeProblem: Equatable, Sendable {
    // Assembly problems, seen before running: they don't count as an attempt.
    case emptyProgram
    case emptyGap
    /// A `se`, `senão` or loop with no line inside.
    case emptyBody
    case unexpectedIndent
    case elseWithoutIf
    /// A line outside the language. Content tests make sure no block gets here.
    case unreadable

    case notFinished
    case tooManyCalls
    case unknownName(String)
    /// `position` counts from zero, as in the code.
    case outOfRange(size: Int, position: Int, isText: Bool)
    case missingKey(String)
    case divisionByZero
    /// Math or a comparison between types that don't match, like text with a number.
    case typeMismatch
    case tooBig
}

struct CodeProblemError: Error, Equatable {
    let problem: CodeProblem
    let line: Int
}

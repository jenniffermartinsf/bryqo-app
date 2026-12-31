/// A pseudocode line with the gaps already filled. `indent` is the indentation level, from 0.
public struct ProgramLine: Equatable, Sendable {
    public let text: String
    public let indent: Int

    public init(text: String, indent: Int) {
        self.text = text
        self.indent = indent
    }
}

indirect enum Expression {
    case literal(CodeValue)
    case items([Expression])
    case table([(key: Expression, value: Expression)])
    case name(String)
    case index(Place)
    case call(function: String, arguments: [Expression])
    case not(Expression)
    case negative(Expression)
    case binary(operator: String, left: Expression, right: Expression)
}

/// `target[position]`, to read or to write.
struct Place {
    let target: Expression
    let position: Expression
}

/// `line` is the position of the line in the program, to point where an error happened.
struct Statement {
    indirect enum Kind {
        case assign(name: String, value: Expression)
        case setItem(Place, value: Expression)
        case append(item: Expression, target: Expression)
        case giveBack(Expression)
        case evaluate(Expression)
        case choose(branches: [Branch], otherwise: [Statement])
        case forEach(name: String, source: Expression, body: [Statement])
        case whileTrue(Expression, body: [Statement])
    }

    let line: Int
    let kind: Kind
}

struct Branch {
    let line: Int
    let condition: Expression
    let body: [Statement]
}

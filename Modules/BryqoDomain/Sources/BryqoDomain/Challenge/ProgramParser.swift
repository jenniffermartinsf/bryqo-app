/// Reads the assembled lines and returns the program, or throws the first assembly problem found.
final class ProgramParser {
    private let lines: [ProgramLine]
    private var index = 0

    init(_ lines: [ProgramLine]) { self.lines = lines }

    func parse() throws(CodeProblemError) -> [Statement] {
        if lines.isEmpty { throw CodeProblemError(problem: .emptyProgram, line: 0) }
        if let line = lines.firstIndex(where: { $0.text.contains(CodeBlock.gap) }) {
            throw CodeProblemError(problem: .emptyGap, line: line)
        }
        return try block(indent: 0)
    }

    private func block(indent: Int) throws(CodeProblemError) -> [Statement] {
        var statements: [Statement] = []
        while index < lines.count, lines[index].indent >= indent {
            if lines[index].indent > indent { throw CodeProblemError(problem: .unexpectedIndent, line: index) }
            statements.append(try statement(indent: indent))
        }
        return statements
    }

    private func statement(indent: Int) throws(CodeProblemError) -> Statement {
        let line = index
        let reader = try LineReader(lines[line].text, line: line)
        if reader.take("se") { return try conditional(reader, start: line, indent: indent) }
        if reader.take("senão") { throw CodeProblemError(problem: .elseWithoutIf, line: line) }
        if reader.take("para") {
            try reader.expect("cada")
            let name = try reader.name()
            try reader.expect("em")
            let source = try reader.expression()
            return Statement(line: line, kind: .forEach(name: name, source: source, body: try body(reader, indent: indent)))
        }
        if reader.take("enquanto") {
            let condition = try reader.expression()
            return Statement(line: line, kind: .whileTrue(condition, body: try body(reader, indent: indent)))
        }
        let kind = try simple(reader, line: line)
        try reader.end()
        index += 1
        return Statement(line: line, kind: kind)
    }

    private func simple(_ reader: LineReader, line: Int) throws(CodeProblemError) -> Statement.Kind {
        if reader.take("devolva") { return .giveBack(try reader.expression()) }
        if reader.take("adicione") {
            // Below comparisons: here `em` separates the item from the list, it doesn't ask if it's there.
            let item = try reader.sum()
            try reader.expect("em")
            return .append(item: item, target: try reader.expression())
        }
        let left = try reader.expression()
        guard reader.take("=") else { return .evaluate(left) }
        switch left {
        case .name(let name): return .assign(name: name, value: try reader.expression())
        case .index(let place): return .setItem(place, value: try reader.expression())
        default: throw CodeProblemError(problem: .unreadable, line: line)
        }
    }

    private func conditional(_ first: LineReader, start: Int, indent: Int) throws(CodeProblemError) -> Statement {
        let condition = try first.expression()
        var branches = [Branch(line: start, condition: condition, body: try body(first, indent: indent))]
        while index < lines.count, lines[index].indent == indent {
            let line = index
            let reader = try LineReader(lines[line].text, line: line)
            guard reader.take("senão") else { break }
            guard reader.take("se") else {
                let otherwise = try body(reader, indent: indent)
                return Statement(line: start, kind: .choose(branches: branches, otherwise: otherwise))
            }
            let next = try reader.expression()
            branches.append(Branch(line: line, condition: next, body: try body(reader, indent: indent)))
        }
        return Statement(line: start, kind: .choose(branches: branches, otherwise: []))
    }

    /// The end of a header (`:`) and the indented lines below it.
    private func body(_ header: LineReader, indent: Int) throws(CodeProblemError) -> [Statement] {
        try header.expect(":")
        try header.end()
        let line = index
        index += 1
        if index >= lines.count || lines[index].indent <= indent {
            throw CodeProblemError(problem: .emptyBody, line: line)
        }
        return try block(indent: indent + 1)
    }
}

/// Reads a line from left to right. Each precedence level is a function.
private final class LineReader {
    private static let comparisons = ["==", "!=", "<=", ">=", "<", ">", "em"]
    private static let keywords: Set<String> = [
        "se", "senão", "para", "cada", "em", "enquanto", "devolva", "adicione",
        "e", "ou", "não", "verdadeiro", "falso",
    ]

    private let tokens: [String]
    private let line: Int
    private var position = 0

    init(_ text: String, line: Int) throws(CodeProblemError) {
        guard let tokens = Self.tokenize(text) else { throw CodeProblemError(problem: .unreadable, line: line) }
        self.tokens = tokens
        self.line = line
    }

    func take(_ token: String) -> Bool {
        guard position < tokens.count, tokens[position] == token else { return false }
        position += 1
        return true
    }

    func expect(_ token: String) throws(CodeProblemError) {
        if !take(token) { throw unreadable }
    }

    func end() throws(CodeProblemError) {
        if position != tokens.count { throw unreadable }
    }

    func name() throws(CodeProblemError) -> String {
        let token = try next()
        guard Self.isName(token) else { throw unreadable }
        return token
    }

    func expression() throws(CodeProblemError) -> Expression {
        try leftToRight(["ou"]) { () throws(CodeProblemError) in try self.conjunction() }
    }

    func sum() throws(CodeProblemError) -> Expression {
        try leftToRight(["+", "-"]) { () throws(CodeProblemError) in try self.product() }
    }

    private func conjunction() throws(CodeProblemError) -> Expression {
        try leftToRight(["e"]) { () throws(CodeProblemError) in try self.negation() }
    }

    private func negation() throws(CodeProblemError) -> Expression {
        take("não") ? .not(try negation()) : try comparison()
    }

    private func comparison() throws(CodeProblemError) -> Expression {
        let left = try sum()
        guard let comparison = Self.comparisons.first(where: take) else { return left }
        return .binary(operator: comparison, left: left, right: try sum())
    }

    private func product() throws(CodeProblemError) -> Expression {
        try leftToRight(["*", "/", "%"]) { () throws(CodeProblemError) in try self.unary() }
    }

    private func unary() throws(CodeProblemError) -> Expression {
        take("-") ? .negative(try unary()) : try indexed()
    }

    private func indexed() throws(CodeProblemError) -> Expression {
        var value = try atom()
        while take("[") {
            value = .index(Place(target: value, position: try expression()))
            try expect("]")
        }
        return value
    }

    private func atom() throws(CodeProblemError) -> Expression {
        let token = try next()
        switch token {
        case "(":
            let inner = try expression()
            try expect(")")
            return inner
        case "[": return .items(try separated(until: "]"))
        case "{": return .table(try entries())
        case "verdadeiro": return .literal(.bool(true))
        case "falso": return .literal(.bool(false))
        default: break
        }
        if token.first == "\"" { return .literal(.text(String(token.dropFirst().dropLast()))) }
        if let number = Double(token) { return .literal(Int(token).map(CodeValue.whole) ?? .number(number)) }
        guard Self.isName(token) else { throw unreadable }
        return take("(") ? .call(function: token, arguments: try separated(until: ")")) : .name(token)
    }

    private func separated(until end: String) throws(CodeProblemError) -> [Expression] {
        if take(end) { return [] }
        var items: [Expression] = []
        repeat { items.append(try expression()) } while take(",")
        try expect(end)
        return items
    }

    private func entries() throws(CodeProblemError) -> [(key: Expression, value: Expression)] {
        if take("}") { return [] }
        var entries: [(key: Expression, value: Expression)] = []
        repeat {
            let key = try expression()
            try expect(":")
            entries.append((key, try expression()))
        } while take(",")
        try expect("}")
        return entries
    }

    private func leftToRight(
        _ operators: [String], operand: () throws(CodeProblemError) -> Expression
    ) throws(CodeProblemError) -> Expression {
        var left = try operand()
        while let found = operators.first(where: take) {
            left = .binary(operator: found, left: left, right: try operand())
        }
        return left
    }

    private func next() throws(CodeProblemError) -> String {
        guard position < tokens.count else { throw unreadable }
        position += 1
        return tokens[position - 1]
    }

    private var unreadable: CodeProblemError { CodeProblemError(problem: .unreadable, line: line) }

    // MARK: - Tokens

    private static func isName(_ token: String) -> Bool {
        guard let first = token.first else { return false }
        return (first.isLetter || first == "_") && !keywords.contains(token)
    }

    private static func isDigit(_ character: Character) -> Bool { character.isASCII && character.isNumber }

    /// `nil` when something isn't part of the language.
    private static func tokenize(_ text: String) -> [String]? {
        var tokens: [String] = []
        var rest = text[...]
        while let first = rest.first {
            if first == " " {
                rest.removeFirst()
                continue
            }
            guard let token = token(at: rest, first: first) else { return nil }
            tokens.append(String(token))
            rest = rest[token.endIndex...]
        }
        return tokens
    }

    private static func token(at rest: Substring, first: Character) -> Substring? {
        if isDigit(first) {
            let whole = rest.prefix(while: isDigit)
            let after = rest[whole.endIndex...]
            guard after.first == "." else { return whole }
            let decimals = after.dropFirst().prefix(while: isDigit)
            return decimals.isEmpty ? whole : rest[..<decimals.endIndex]
        }
        if first == "\"" {
            guard let close = rest.dropFirst().firstIndex(of: "\"") else { return nil }
            return rest[...close]
        }
        if first.isLetter || first == "_" {
            return rest.prefix { $0.isLetter || $0 == "_" || isDigit($0) }
        }
        if ["==", "!=", "<=", ">="].contains(rest.prefix(2)) { return rest.prefix(2) }
        return "-+*/%<>=()[]{}:,".contains(first) ? rest.prefix(1) : nil
    }
}

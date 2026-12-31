/// Runs a pseudocode function. Nothing here touches the device, and everything has a limit: steps,
/// nested calls and the size of values. Code that never ends becomes an error, never a frozen app.
///
/// Each run uses a new instance.
final class Interpreter {
    static let maxSteps = 10_000
    static let maxCalls = 100
    static let maxSize = 1_000
    static let maxDepth = 20

    private typealias Variables = [String: RuntimeValue]

    private let function: FunctionSignature
    private let program: [Statement]
    private var steps = 0
    private var calls = 0
    private var line = 0

    init(function: FunctionSignature, program: [Statement]) {
        self.function = function
        self.program = program
    }

    func run(_ arguments: [CodeValue]) throws(CodeProblemError) -> CodeValue {
        var values: [RuntimeValue] = []
        for argument in arguments { values.append(try load(argument, depth: 0)) }
        return try unload(try call(values), depth: 0)
    }

    /// Comparing also spends steps: a huge result can't freeze the app here either.
    func areEqual(_ left: CodeValue, _ right: CodeValue) throws(CodeProblemError) -> Bool {
        try same(try load(left, depth: 0), try load(right, depth: 0), depth: 0)
    }

    // MARK: - Statements

    private func call(_ arguments: [RuntimeValue]) throws(CodeProblemError) -> RuntimeValue {
        guard arguments.count == function.parameters.count else { throw failure(.typeMismatch) }
        calls += 1
        guard calls <= Self.maxCalls else { throw failure(.tooManyCalls) }
        let callLine = line
        var variables = Variables(zip(function.parameters, arguments), uniquingKeysWith: { $1 })
        let result = try execute(program, &variables) ?? .nothing
        line = callLine
        calls -= 1
        return result
    }

    /// The returned value, or `nil` if the block ended without `devolva`.
    private func execute(
        _ statements: [Statement], _ variables: inout Variables
    ) throws(CodeProblemError) -> RuntimeValue? {
        for statement in statements {
            try step(at: statement.line)
            if let result = try execute(statement, &variables) { return result }
        }
        return nil
    }

    private func execute(
        _ statement: Statement, _ variables: inout Variables
    ) throws(CodeProblemError) -> RuntimeValue? {
        switch statement.kind {
        case .assign(let name, let value):
            variables[name] = try evaluate(value, variables)
        case .setItem(let place, let value):
            try setItem(place, value, variables)
        case .append(let item, let target):
            let item = try evaluate(item, variables)
            guard case .items(let list) = try evaluate(target, variables) else { throw failure(.typeMismatch) }
            guard list.items.count < Self.maxSize else { throw failure(.tooBig) }
            list.items.append(item)
        case .giveBack(let value):
            return try evaluate(value, variables)
        case .evaluate(let value):
            _ = try evaluate(value, variables)
        case .choose(let branches, let otherwise):
            for branch in branches {
                line = branch.line
                if try isTrue(branch.condition, variables) { return try execute(branch.body, &variables) }
            }
            return try execute(otherwise, &variables)
        case .forEach(let name, let source, let body):
            return try forEach(name, source, body, line: statement.line, &variables)
        case .whileTrue(let condition, let body):
            while try isTrue(condition, variables) {
                if let result = try execute(body, &variables) { return result }
                try step(at: statement.line)
            }
        }
        return nil
    }

    private func forEach(
        _ name: String, _ source: Expression, _ body: [Statement], line: Int, _ variables: inout Variables
    ) throws(CodeProblemError) -> RuntimeValue? {
        let list = switch try evaluate(source, variables) {
        // The list itself, not a copy: adding during the loop makes it longer, as in Python.
        case .items(let list): list
        case .text(let text): RuntimeValue.ItemList(text.map { .text(String($0)) })
        case .table(let table): RuntimeValue.ItemList(table.keys.map(\.value))
        default: throw failure(.typeMismatch)
        }
        var index = 0
        while index < list.items.count {
            try step(at: line)
            variables[name] = list.items[index]
            index += 1
            if let result = try execute(body, &variables) { return result }
        }
        return nil
    }

    private func setItem(
        _ place: Place, _ value: Expression, _ variables: Variables
    ) throws(CodeProblemError) {
        let value = try evaluate(value, variables)
        let target = try evaluate(place.target, variables)
        let position = try evaluate(place.position, variables)
        switch target {
        case .items(let list):
            list.items[try index(position, size: list.items.count, isText: false)] = value
        case .table(let table):
            table.set(value, for: try key(position))
            if table.count > Self.maxSize { throw failure(.tooBig) }
        default: throw failure(.typeMismatch)
        }
    }

    // MARK: - Expressions

    private func evaluate(_ expression: Expression, _ variables: Variables) throws(CodeProblemError) -> RuntimeValue {
        switch expression {
        case .literal(let value):
            return try load(value, depth: 0)
        case .items(let expressions):
            return .items(RuntimeValue.ItemList(try evaluateAll(expressions, variables)))
        case .table(let entries):
            let table = RuntimeValue.Table()
            for entry in entries {
                let key = try key(try evaluate(entry.key, variables))
                table.set(try evaluate(entry.value, variables), for: key)
            }
            return .table(table)
        case .name(let name):
            guard let value = variables[name] else { throw failure(.unknownName(name)) }
            return value
        case .index(let place):
            return try item(of: try evaluate(place.target, variables), at: try evaluate(place.position, variables))
        case .call(let name, let arguments):
            return try invoke(name, try evaluateAll(arguments, variables))
        case .not(let value):
            return .bool(!(try isTrue(value, variables)))
        case .negative(let value):
            return try calculate("-", .whole(0), try evaluate(value, variables))
        // The right side is read only when it matters.
        case .binary("e", let left, let right):
            return .bool(try isTrue(left, variables) ? try isTrue(right, variables) : false)
        case .binary("ou", let left, let right):
            return .bool(try isTrue(left, variables) ? true : try isTrue(right, variables))
        case .binary(let name, let left, let right):
            return try binary(name, try evaluate(left, variables), try evaluate(right, variables))
        }
    }

    private func evaluateAll(
        _ expressions: [Expression], _ variables: Variables
    ) throws(CodeProblemError) -> [RuntimeValue] {
        var values: [RuntimeValue] = []
        for expression in expressions { values.append(try evaluate(expression, variables)) }
        return values
    }

    private func isTrue(_ condition: Expression, _ variables: Variables) throws(CodeProblemError) -> Bool {
        guard case .bool(let value) = try evaluate(condition, variables) else { throw failure(.typeMismatch) }
        return value
    }

    private func invoke(_ name: String, _ arguments: [RuntimeValue]) throws(CodeProblemError) -> RuntimeValue {
        if name == function.name { return try call(arguments) }
        guard arguments.count == 1 else { throw failure(.typeMismatch) }
        switch (name, arguments[0]) {
        case ("tamanho", .items(let list)): return .whole(list.items.count)
        case ("tamanho", .text(let text)): return .whole(text.count)
        case ("tamanho", .table(let table)): return .whole(table.count)
        case ("inteiro", .whole(let value)): return .whole(value)
        case ("inteiro", .decimal(let value)): return .number(value.rounded(.towardZero))
        case ("retire_primeiro", .items(let list)):
            guard !list.items.isEmpty else { throw failure(.outOfRange(size: 0, position: 0, isText: false)) }
            return list.items.removeFirst()
        case ("retire_último", .items(let list)):
            guard let last = list.items.popLast() else {
                throw failure(.outOfRange(size: 0, position: 0, isText: false))
            }
            return last
        case ("tamanho", _), ("inteiro", _), ("retire_primeiro", _), ("retire_último", _):
            throw failure(.typeMismatch)
        default: throw failure(.unknownName(name))
        }
    }

    private func item(of target: RuntimeValue, at position: RuntimeValue) throws(CodeProblemError) -> RuntimeValue {
        switch target {
        case .items(let list):
            return list.items[try index(position, size: list.items.count, isText: false)]
        case .text(let text):
            let offset = try index(position, size: text.count, isText: true)
            return .text(String(text[text.index(text.startIndex, offsetBy: offset)]))
        case .table(let table):
            let key = try key(position)
            guard let value = table[key] else {
                throw failure(.missingKey(try unload(position, depth: 0).formatted))
            }
            return value
        default: throw failure(.typeMismatch)
        }
    }

    private func index(_ position: RuntimeValue, size: Int, isText: Bool) throws(CodeProblemError) -> Int {
        guard case .whole(let index) = position else { throw failure(.typeMismatch) }
        guard (0..<size).contains(index) else {
            throw failure(.outOfRange(size: size, position: index, isText: isText))
        }
        return index
    }

    private func key(_ value: RuntimeValue) throws(CodeProblemError) -> RuntimeValue.Key {
        guard let key = value.key else { throw failure(.typeMismatch) }
        return key
    }

    // MARK: - Operators

    private func binary(
        _ name: String, _ left: RuntimeValue, _ right: RuntimeValue
    ) throws(CodeProblemError) -> RuntimeValue {
        switch name {
        case "==": .bool(try same(left, right, depth: 0))
        case "!=": .bool(!(try same(left, right, depth: 0)))
        case "em": .bool(try contains(right, left))
        case "<": .bool(try compare(left, right) < 0)
        case "<=": .bool(try compare(left, right) <= 0)
        case ">": .bool(try compare(left, right) > 0)
        case ">=": .bool(try compare(left, right) >= 0)
        default: try calculate(name, left, right)
        }
    }

    private func contains(_ container: RuntimeValue, _ item: RuntimeValue) throws(CodeProblemError) -> Bool {
        switch (container, item) {
        case (.items(let list), _):
            for element in list.items where try same(element, item, depth: 0) { return true }
            return false
        case (.table(let table), _): return table[try key(item)] != nil
        case (.text(let text), .text(let part)): return part.isEmpty || text.contains(part)
        default: throw failure(.typeMismatch)
        }
    }

    /// Negative, zero or positive, like a subtraction.
    private func compare(_ left: RuntimeValue, _ right: RuntimeValue) throws(CodeProblemError) -> Int {
        switch (left, right) {
        case (.whole(let l), .whole(let r)): return l < r ? -1 : (l == r ? 0 : 1)
        case (.text(let l), .text(let r)):
            return l == r ? 0 : (l.utf16.lexicographicallyPrecedes(r.utf16) ? -1 : 1)
        default:
            let l = try number(left)
            let r = try number(right)
            return l < r ? -1 : (l == r ? 0 : 1)
        }
    }

    private func calculate(
        _ name: String, _ left: RuntimeValue, _ right: RuntimeValue
    ) throws(CodeProblemError) -> RuntimeValue {
        switch (left, right) {
        case (.whole(let l), .whole(let r)):
            return try calculate(name, l, r)
        case (.text(let l), .text(let r)) where name == "+":
            guard l.count + r.count <= Self.maxSize else { throw failure(.tooBig) }
            return .text(l + r)
        case (.items(let l), .items(let r)) where name == "+":
            guard l.items.count + r.items.count <= Self.maxSize else { throw failure(.tooBig) }
            return .items(RuntimeValue.ItemList(l.items + r.items))
        default:
            return try calculate(name, try number(left), try number(right))
        }
    }

    private func calculate(_ name: String, _ left: Int, _ right: Int) throws(CodeProblemError) -> RuntimeValue {
        let result: (partialValue: Int, overflow: Bool)
        switch name {
        case "+": result = left.addingReportingOverflow(right)
        case "-": result = left.subtractingReportingOverflow(right)
        case "*": result = left.multipliedReportingOverflow(by: right)
        case "%":
            guard right != 0 else { throw failure(.divisionByZero) }
            // The remainder follows the sign of the divisor, as in Python.
            let remainder = left.remainderReportingOverflow(dividingBy: right).partialValue
            result = (remainder != 0 && (remainder < 0) != (right < 0) ? remainder + right : remainder, false)
        default:
            guard right != 0, right != -1, left % right == 0 else {
                return try calculate(name, Double(left), Double(right))
            }
            result = (left / right, false)
        }
        guard !result.overflow else { throw failure(.tooBig) }
        return .whole(result.partialValue)
    }

    private func calculate(_ name: String, _ left: Double, _ right: Double) throws(CodeProblemError) -> RuntimeValue {
        if right == 0, name == "/" || name == "%" { throw failure(.divisionByZero) }
        let result = switch name {
        case "+": left + right
        case "-": left - right
        case "*": left * right
        case "/": left / right
        default: left - (left / right).rounded(.down) * right
        }
        guard result.isFinite else { throw failure(.tooBig) }
        return .number(result)
    }

    private func number(_ value: RuntimeValue) throws(CodeProblemError) -> Double {
        switch value {
        case .whole(let value): return Double(value)
        case .decimal(let value): return value
        default: throw failure(.typeMismatch)
        }
    }

    private func same(_ left: RuntimeValue, _ right: RuntimeValue, depth: Int) throws(CodeProblemError) -> Bool {
        try guardDepth(depth)
        switch (left, right) {
        case (.items(let l), .items(let r)):
            guard l.items.count == r.items.count else { return false }
            for (l, r) in zip(l.items, r.items) where !(try same(l, r, depth: depth + 1)) { return false }
            return true
        case (.table(let l), .table(let r)):
            guard l.count == r.count else { return false }
            for key in l.keys {
                guard let l = l[key], let r = r[key], try same(l, r, depth: depth + 1) else { return false }
            }
            return true
        case (.nothing, .nothing): return true
        default:
            guard let l = left.key, let r = right.key else { return false }
            return l == r
        }
    }

    // MARK: - In and out

    private func load(_ value: CodeValue, depth: Int) throws(CodeProblemError) -> RuntimeValue {
        try guardDepth(depth)
        switch value {
        case .whole(let value): return .whole(value)
        case .decimal(let value): return .decimal(value)
        case .text(let value): return .text(value)
        case .bool(let value): return .bool(value)
        case .nothing: return .nothing
        case .items(let items):
            let list = RuntimeValue.ItemList([])
            for item in items { list.items.append(try load(item, depth: depth + 1)) }
            return .items(list)
        case .table(let content):
            let table = RuntimeValue.Table()
            for entry in content.entries {
                let key = try key(try load(entry.key, depth: 0))
                table.set(try load(entry.value, depth: depth + 1), for: key)
            }
            return .table(table)
        }
    }

    private func unload(_ value: RuntimeValue, depth: Int) throws(CodeProblemError) -> CodeValue {
        try guardDepth(depth)
        switch value {
        case .whole(let value): return .whole(value)
        case .decimal(let value): return .decimal(value)
        case .text(let value): return .text(value)
        case .bool(let value): return .bool(value)
        case .nothing: return .nothing
        case .items(let list):
            var items: [CodeValue] = []
            for item in list.items { items.append(try unload(item, depth: depth + 1)) }
            return .items(items)
        case .table(let table):
            var entries: [CodeTable.Entry] = []
            for key in table.keys {
                guard let item = table[key] else { continue }
                entries.append(.init(key: try unload(key.value, depth: 0), value: try unload(item, depth: depth + 1)))
            }
            return .table(CodeTable(entries))
        }
    }

    // MARK: - Limits

    /// A list can contain itself: walking through values also spends steps and has a bottom.
    private func guardDepth(_ depth: Int) throws(CodeProblemError) {
        if depth > Self.maxDepth { throw failure(.tooBig) }
        if depth > 0 { try step(at: line) }
    }

    private func step(at line: Int) throws(CodeProblemError) {
        self.line = line
        steps += 1
        if steps > Self.maxSteps { throw failure(.notFinished) }
    }

    private func failure(_ problem: CodeProblem) -> CodeProblemError {
        CodeProblemError(problem: problem, line: line)
    }
}

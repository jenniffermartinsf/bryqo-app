/// A workshop challenge: the person builds the body of a function with blocks and the app runs it.
public struct Challenge: Identifiable, Equatable, Sendable {
    public let id: String
    public let title: String
    public let level: ChallengeLevel
    public let topic: ChallengeTopic
    /// The lessons that teach what the challenge uses: it opens once all of them are done.
    public let lessonIds: [String]
    public let statement: String
    public let function: FunctionSignature
    /// The right blocks and the ones that don't belong. Each can be used once.
    public let blocks: [CodeBlock]
    /// The first case is the example in the statement.
    public let cases: [TestCase]
    /// A reference solution. Others are valid too: the cases decide.
    public let solution: [PlacedBlock]
    public let hint: String
    public let explanation: String
    /// The same solution in Python.
    public let python: String

    public init(id: String, title: String, level: ChallengeLevel, topic: ChallengeTopic, lessonIds: [String],
                statement: String, function: FunctionSignature, blocks: [CodeBlock], cases: [TestCase],
                solution: [PlacedBlock], hint: String, explanation: String, python: String) {
        self.id = id
        self.title = title
        self.level = level
        self.topic = topic
        self.lessonIds = lessonIds
        self.statement = statement
        self.function = function
        self.blocks = blocks
        self.cases = cases
        self.solution = solution
        self.hint = hint
        self.explanation = explanation
        self.python = python
    }

    public func block(_ id: String) -> CodeBlock? { blocks.first { $0.id == id } }

    public func program(_ placed: [PlacedBlock]) -> [ProgramLine] {
        placed.compactMap { line in
            block(line.blockId).map { ProgramLine(text: $0.fill(line.choices), indent: line.indent) }
        }
    }
}

/// The raw value is the one the content file uses.
public enum ChallengeLevel: String, CaseIterable, Sendable { case warmUp, base, interview }

/// The raw value is the one the content file uses.
public enum ChallengeTopic: String, CaseIterable, Sendable {
    case conditions, loops, texts, lists, search, sorting, stacksAndQueues, dictionaries, recursion, booleanLogic
}

public struct FunctionSignature: Equatable, Sendable {
    public let name: String
    public let parameters: [String]

    public init(name: String, parameters: [String]) {
        self.name = name
        self.parameters = parameters
    }

    public var header: String { "função \(name)(\(parameters.joined(separator: ", "))):" }

    public func call(with arguments: [CodeValue]) -> String {
        "\(name)(\(arguments.map(\.formatted).joined(separator: ", ")))"
    }
}

/// A line of code to place. Each `gap` in `text` has a list of values in `gaps`, in order.
public struct CodeBlock: Identifiable, Equatable, Sendable {
    public static let gap = "___"

    public let id: String
    public let text: String
    public let gaps: [[String]]
    /// The text around the gaps: always one piece more than `gaps`.
    public let parts: [String]

    public init(id: String, text: String, gaps: [[String]] = []) {
        self.id = id
        self.text = text
        self.gaps = gaps
        var parts: [String] = []
        var rest = text[...]
        while let range = rest.firstRange(of: Self.gap) {
            parts.append(String(rest[..<range.lowerBound]))
            rest = rest[range.upperBound...]
        }
        self.parts = parts + [String(rest)]
    }

    /// A gap without a choice stays as `gap`, and the code doesn't run.
    public func fill(_ choices: [String?]) -> String {
        parts.enumerated().dropFirst().reduce(parts[0]) { filled, part in
            let index = part.offset - 1
            let choice = choices.indices.contains(index) ? choices[index] : nil
            return filled + (choice ?? Self.gap) + part.element
        }
    }
}

public struct PlacedBlock: Equatable, Sendable {
    public let blockId: String
    public var indent: Int
    public var choices: [String?]

    public init(_ blockId: String, indent: Int = 0, choices: [String?] = []) {
        self.blockId = blockId
        self.indent = indent
        self.choices = choices
    }
}

public struct TestCase: Equatable, Sendable {
    public let arguments: [CodeValue]
    public let expected: CodeValue

    public init(arguments: [CodeValue], expected: CodeValue) {
        self.arguments = arguments
        self.expected = expected
    }
}

import BryqoDomain
import Foundation

/// The workshop's challenges, from `challenges.json`.
nonisolated struct ChallengeSet: VersionedContent {
    static let file = ContentFile.challenges

    let version: Int
    let challenges: [Challenge]
    let droppedIds: [String]
    var isEmpty: Bool { challenges.isEmpty }

    /// A broken, unknown or repeated challenge is dropped alone.
    init(json: Data) throws {
        let dto = try JSONDecoder().decode(ChallengesDTO.self, from: json)
        // Read twice: `JSONDecoder` loses the order of the keys, which shows in the test cases.
        let ordered = OrderedJSON(validJSON: json)["challenges"]?.items ?? []
        version = dto.version
        var seen = Set<String>()
        var dropped: [String] = []
        challenges = zip(dto.challenges, ordered).compactMap { item, json in
            if let challenge = item.toDomain(cases: json["cases"]?.items ?? []), seen.insert(challenge.id).inserted {
                return challenge
            }
            dropped.append(item.id)
            return nil
        }
        droppedIds = dropped
    }
}

nonisolated struct ChallengesDTO: Decodable, Sendable {
    let version: Int
    let challenges: [ChallengeDTO]
}

nonisolated struct ChallengeDTO: Decodable, Sendable {
    let id: String
    let title: String
    /// Kept as strings: a new value drops the challenge instead of failing the whole decode.
    let level: String
    let topic: String
    let lessonIds: [String]
    let statement: String
    let function: String
    let params: [String]
    let blocks: [CodeBlockDTO]
    let solution: [PlacedBlockDTO]
    let hint: String
    let explanation: String
    /// One line per item, so the file stays readable.
    let python: [String]

    func toDomain(cases: [OrderedJSON]) -> Challenge? {
        let blocks = blocks.map { CodeBlock(id: $0.id, text: $0.text, gaps: $0.gaps ?? []) }
        let blockIds = Set(blocks.map(\.id))
        let cases = cases.compactMap(TestCase.init(json:))
        guard ContentID.isValid(id), !lessonIds.isEmpty, lessonIds.allSatisfy(ContentID.isValid),
              blockIds.count == blocks.count,
              blocks.allSatisfy({ $0.parts.count == $0.gaps.count + 1 && !$0.gaps.contains([]) }),
              !solution.isEmpty, solution.allSatisfy({ blockIds.contains($0.block) }),
              !cases.isEmpty, cases.allSatisfy({ $0.arguments.count == params.count }),
              let level = ChallengeLevel(rawValue: level), let topic = ChallengeTopic(rawValue: topic) else { return nil }
        return Challenge(
            id: id, title: title, level: level, topic: topic, lessonIds: lessonIds, statement: statement,
            function: FunctionSignature(name: function, parameters: params), blocks: blocks, cases: cases,
            solution: solution.map { PlacedBlock($0.block, indent: $0.indent ?? 0, choices: $0.choices ?? []) },
            hint: hint, explanation: explanation, python: python.joined(separator: "\n")
        )
    }
}

nonisolated struct CodeBlockDTO: Decodable, Sendable {
    let id: String
    let text: String
    let gaps: [[String]]?
}

nonisolated struct PlacedBlockDTO: Decodable, Sendable {
    let block: String
    let indent: Int?
    let choices: [String]?
}

private nonisolated extension TestCase {
    init?(json: OrderedJSON) {
        guard let arguments = json["args"]?.items, let expected = json["expected"] else { return nil }
        self.init(arguments: arguments.map(CodeValue.init(json:)), expected: CodeValue(json: expected))
    }
}

private nonisolated extension CodeValue {
    init(json: OrderedJSON) {
        self = switch json {
        case .null: .nothing
        case .bool(let value): .bool(value)
        case .number(let text): Int(text).map(CodeValue.whole) ?? .number(Double(text) ?? 0)
        case .string(let value): .text(value)
        case .array(let items): .items(items.map(CodeValue.init(json:)))
        case .object(let members):
            .table(CodeTable(members.map { .init(key: .text($0.key), value: CodeValue(json: $0.value)) }))
        }
    }
}

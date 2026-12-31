import Foundation
@testable import BryqoDomain

/// Small and predictable content: two units, with two lessons and one.
enum TestContent {
    static func lesson(_ id: String, xp: Int = 20, minutes: Int = 4) -> Lesson {
        Lesson(
            id: id, title: "Lição \(id)", subtitle: "Subtítulo \(id)", estimatedMinutes: minutes, xpReward: xp,
            materialReward: "Material \(id)",
            steps: [LessonStep(id: "\(id)-s", kind: .story, title: "História", body: "Era uma vez…")]
        )
    }

    static func question(_ id: String, _ lessonId: String, _ level: MasteryLevel = .understand) -> PracticeQuestion {
        PracticeQuestion(
            id: id, lessonId: lessonId, level: level, kind: .singleChoice,
            exercise: Exercise(
                prompt: "Pergunta \(id)",
                options: [ExerciseOption(id: "a", text: "Certa"), ExerciseOption(id: "b", text: "Errada")],
                correctOptionIds: ["a"], explanation: "Porque sim."
            )
        )
    }

    /// Five questions about one concept, split like the real content: 2 + 2 + 1.
    static func questions(for lessonId: String) -> [PracticeQuestion] {
        [MasteryLevel.understand, .understand, .apply, .apply, .interview].enumerated().map {
            question("\(lessonId)-\($0 + 1)", lessonId, $1)
        }
    }

    /// Return the larger of two numbers: one gap, one `se` and a block that doesn't belong.
    static func challenge(_ id: String, _ lessonIds: String..., extraBlocks: [CodeBlock] = []) -> Challenge {
        Challenge(
            id: id, title: "Desafio \(id)", level: .warmUp, topic: .conditions, lessonIds: lessonIds,
            statement: "Devolva o maior dos dois números.",
            function: FunctionSignature(name: "maior", parameters: ["a", "b"]),
            blocks: [
                CodeBlock(id: "if", text: "se a ___ b:", gaps: [["<", ">"]]),
                CodeBlock(id: "a", text: "devolva a"),
                CodeBlock(id: "b", text: "devolva b"),
                CodeBlock(id: "sum", text: "devolva a + b"),
            ] + extraBlocks,
            cases: [
                TestCase(arguments: [.whole(3), .whole(8)], expected: .whole(8)),
                TestCase(arguments: [.whole(9), .whole(2)], expected: .whole(9)),
            ],
            solution: [PlacedBlock("if", choices: [">"]), PlacedBlock("a", indent: 1), PlacedBlock("b")],
            hint: "Compare os dois.", explanation: "Se a não é maior, b serve.",
            python: "def maior(a, b):\n    if a > b:\n        return a\n    return b"
        )
    }

    static let questions = ["l1", "l2", "l3"].flatMap(questions(for:))

    static let units = [
        LearningUnit(id: "u1", title: "Unidade 1", subtitle: "Primeira", lessons: [lesson("l1"), lesson("l2")]),
        LearningUnit(id: "u2", title: "Unidade 2", subtitle: "Segunda", lessons: [lesson("l3")]),
    ]
}

/// The same draws every time, for a given seed.
struct SeededGenerator: RandomNumberGenerator {
    private var state: UInt64

    init(seed: UInt64) { state = seed }

    // SplitMix64
    mutating func next() -> UInt64 {
        state &+= 0x9E37_79B9_7F4A_7C15
        var z = state
        z = (z ^ (z >> 30)) &* 0xBF58_476D_1CE4_E5B9
        z = (z ^ (z >> 27)) &* 0x94D0_49BB_1331_11EB
        return z ^ (z >> 31)
    }
}

let saoPaulo = TimeZone(identifier: "America/Sao_Paulo")!

func day(_ iso: String) -> CalendarDay { CalendarDay(iso: iso)! }

/// `at("2026-12-20", 23, 10)`: that time in São Paulo.
func at(_ iso: String, _ hour: Int, _ minute: Int = 0) -> Date {
    day(iso).date(atHour: hour, in: saoPaulo) + Double(minute) * 60
}

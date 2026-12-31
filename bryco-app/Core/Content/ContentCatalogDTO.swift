import Foundation

// Wire format of the remote lesson catalog. These types mirror the JSON, not the app:
// `toDomain()` maps them into the domain's models and drops anything that would break a lesson.
// Keeping the two apart means the files can evolve without touching the views.

nonisolated struct ContentCatalogDTO: Codable, Equatable, Sendable {
    var version: Int
    var units: [UnitDTO]
    /// Without declared tracks, everything belongs to the base.
    var tracks: [TrackDTO]?
}

nonisolated struct TrackDTO: Codable, Equatable, Sendable {
    let id: String
    let title: String
    let subtitle: String
}

nonisolated struct UnitDTO: Codable, Equatable, Sendable {
    let id: String
    var title: String
    let subtitle: String
    var lessons: [LessonDTO]
    var trackId: String?
}

nonisolated struct LessonDTO: Codable, Equatable, Sendable {
    var id: String
    let title: String
    let subtitle: String
    var estimatedMinutes: Int
    var xpReward: Int
    let materialReward: String
    var steps: [StepDTO]
}

nonisolated struct StepDTO: Codable, Equatable, Sendable {
    let id: String
    /// Kept as a string: an unknown kind sent by a newer server is skipped instead of failing
    /// the whole decode.
    let kind: String
    let title: String
    let body: String
    var exercise: ExerciseDTO?
    var variableTrace: VariableTraceDTO?
    var binarySearch: BinarySearchDTO?
}

nonisolated struct ExerciseDTO: Codable, Equatable, Sendable {
    let prompt: String
    let options: [OptionDTO]
    let correctOptionIds: [String]
    let explanation: String
    var codeSnippet: CodeSnippetDTO?
}

nonisolated struct OptionDTO: Codable, Equatable, Sendable {
    let id: String
    let text: String
}

nonisolated struct CodeSnippetDTO: Codable, Equatable, Sendable {
    let code: String
    let language: String
}

nonisolated struct VariableTraceDTO: Codable, Equatable, Sendable {
    let intro: String
    let codeLines: [String]
    let language: String
    let steps: [VariableTraceStepDTO]
}

nonisolated struct VariableTraceStepDTO: Codable, Equatable, Sendable {
    let highlightedLine: Int
    let prompt: String
    let variable: String
    let options: [String]
    let correctAnswer: String
    let explanation: String
}

nonisolated struct BinarySearchDTO: Codable, Equatable, Sendable {
    let intro: String
    let array: [Int]
    let target: Int
}

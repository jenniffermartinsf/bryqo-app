import BryqoDomain
import Foundation

/// The lessons, from `catalog.json`.
nonisolated struct LessonCatalog: VersionedContent {
    static let file = ContentFile.catalog

    let version: Int
    let units: [LearningUnit]
    let droppedIds: [String]
    var isEmpty: Bool { units.isEmpty }

    init(json: Data) throws {
        self.init(try JSONDecoder().decode(ContentCatalogDTO.self, from: json))
    }

    /// A lesson with a broken step is dropped; a unit left with no lessons is dropped too.
    init(_ dto: ContentCatalogDTO) {
        version = dto.version
        droppedIds = dto.units.flatMap(\.lessons).filter { $0.toDomain() == nil }.map(\.id)
        let tracks = Dictionary(
            (dto.tracks ?? []).map { ($0.id, Track(id: $0.id, title: $0.title, subtitle: $0.subtitle)) },
            uniquingKeysWith: { first, _ in first }
        )
        units = dto.units.compactMap { unit in
            let lessons = unit.lessons.compactMap { $0.toDomain() }
            guard !lessons.isEmpty else { return nil }
            // A track the catalog doesn't declare would have no name: the unit stays in the base.
            let track = unit.trackId.flatMap { tracks[$0] } ?? tracks[Track.base.id] ?? .base
            return LearningUnit(id: unit.id, title: unit.title, subtitle: unit.subtitle, lessons: lessons, track: track)
        }
    }
}

/// Lesson and challenge ids become Firestore document ids or fields: a "/" there would be read as
/// a path and crash.
nonisolated enum ContentID {
    static let maxLength = 100

    static func isValid(_ id: String) -> Bool {
        !id.isEmpty && id.count <= maxLength && !id.contains("/")
            && id != "." && id != ".." && !(id.hasPrefix("__") && id.hasSuffix("__"))
    }
}

nonisolated extension LessonDTO {
    /// Highest XP a lesson can award. The bundled lessons give 15 to 30.
    static let maxXpReward = 100

    func toDomain() -> Lesson? {
        // The catalog comes from the network: numbers out of range would overflow the XP total
        // or push it past what the cloud rules accept.
        guard ContentID.isValid(id), (0...Self.maxXpReward).contains(xpReward), (1...60).contains(estimatedMinutes) else {
            return nil
        }
        let mapped = steps.map { $0.toDomain() }
        // Every step must be valid: skipping one silently could leave a lesson that no
        // longer makes sense, so the whole lesson is dropped instead.
        guard !mapped.isEmpty, !mapped.contains(where: { $0 == nil }) else { return nil }
        return Lesson(
            id: id, title: title, subtitle: subtitle,
            estimatedMinutes: estimatedMinutes, xpReward: xpReward,
            materialReward: materialReward, steps: mapped.compactMap { $0 }
        )
    }
}

nonisolated extension StepDTO {
    func toDomain() -> LessonStep? {
        guard let kind = LessonStepKind(rawValue: kind) else { return nil }
        let exercise = exercise?.toDomain()
        let trace = variableTrace?.toDomain()
        let search = binarySearch?.toDomain()

        switch kind {
        case .singleChoice, .trueFalse, .ordering, .codeCompletion:
            guard exercise != nil else { return nil }
        case .variableTrace:
            guard trace != nil else { return nil }
        case .binarySearch:
            guard search != nil else { return nil }
        case .story, .concept, .summary:
            break
        }
        return LessonStep(id: id, kind: kind, title: title, body: body,
                          exercise: exercise, variableTrace: trace, binarySearch: search)
    }
}

nonisolated extension ExerciseDTO {
    func toDomain() -> Exercise? {
        let optionIds = Set(options.map(\.id))
        guard !options.isEmpty, !correctOptionIds.isEmpty,
              Set(correctOptionIds).isSubset(of: optionIds) else { return nil }
        return Exercise(
            prompt: prompt,
            options: options.map { ExerciseOption(id: $0.id, text: $0.text) },
            correctOptionIds: correctOptionIds,
            explanation: explanation,
            codeSnippet: codeSnippet.map { CodeSnippet(code: $0.code, language: CodeLanguage(rawValue: $0.language) ?? .generic) }
        )
    }
}

nonisolated extension VariableTraceDTO {
    func toDomain() -> VariableTraceExercise? {
        let valid = !steps.isEmpty && steps.allSatisfy {
            codeLines.indices.contains($0.highlightedLine) && $0.options.contains($0.correctAnswer)
        }
        guard valid else { return nil }
        return VariableTraceExercise(
            intro: intro, codeLines: codeLines, language: CodeLanguage(rawValue: language) ?? .generic,
            steps: steps.map {
                VariableTraceStep(highlightedLine: $0.highlightedLine, prompt: $0.prompt, variable: $0.variable,
                                  options: $0.options, correctAnswer: $0.correctAnswer, explanation: $0.explanation)
            }
        )
    }
}

nonisolated extension BinarySearchDTO {
    func toDomain() -> BinarySearchExercise? {
        guard !array.isEmpty, array == array.sorted() else { return nil }
        return BinarySearchExercise(intro: intro, array: array, target: target)
    }
}

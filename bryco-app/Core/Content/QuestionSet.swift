import BryqoDomain
import Foundation

/// The quick questions of the training and the reviews, from `exercises.json`.
nonisolated struct QuestionSet: VersionedContent {
    static let file = ContentFile.exercises

    let version: Int
    let questions: [PracticeQuestion]
    let droppedIds: [String]
    var isEmpty: Bool { questions.isEmpty }

    init(json: Data) throws {
        self.init(try JSONDecoder().decode(QuestionsDTO.self, from: json))
    }

    /// A broken, unknown or repeated question is dropped alone.
    init(_ dto: QuestionsDTO) {
        version = dto.version
        var seen = Set<String>()
        var dropped: [String] = []
        questions = dto.questions.compactMap { item in
            if let question = item.toDomain(), seen.insert(question.id).inserted { return question }
            dropped.append(item.id)
            return nil
        }
        droppedIds = dropped
    }
}

nonisolated struct QuestionsDTO: Decodable, Sendable {
    let version: Int
    let questions: [QuestionDTO]
}

nonisolated struct QuestionDTO: Decodable, Sendable {
    let id: String
    let lessonId: String
    /// Kept as strings: a new value drops the question instead of failing the whole decode.
    let level: String
    let kind: String
    let exercise: ExerciseDTO

    func toDomain() -> PracticeQuestion? {
        // Both kinds have a single right answer.
        guard !id.isEmpty, ContentID.isValid(lessonId),
              let level = Self.levels[level], let kind = PracticeQuestion.Kind(rawValue: kind),
              let exercise = exercise.toDomain(), exercise.correctOptionIds.count == 1 else { return nil }
        return PracticeQuestion(id: id, lessonId: lessonId, level: level, kind: kind, exercise: exercise)
    }

    private static let levels: [String: MasteryLevel] = [
        "understand": .understand, "apply": .apply, "interview": .interview,
    ]
}

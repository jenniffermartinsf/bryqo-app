import BryqoDomain

/// The summaries of a unit's finished lessons, to read again without internet.
nonisolated struct UnitNotes: Hashable, Identifiable {
    struct Note: Hashable, Identifiable {
        /// The summary's step.
        let id: String
        let lessonTitle: String
        let title: String
        let body: String
    }

    let id: String
    let unitTitle: String
    let notes: [Note]

    var countText: String { notes.count == 1 ? "1 resumo salvo offline" : "\(notes.count) resumos salvos offline" }

    /// Units with nothing finished stay out.
    static func list(units: [LearningUnit], completed: Set<String>) -> [UnitNotes] {
        units.compactMap { unit in
            let notes = unit.lessons.filter { completed.contains($0.id) }.flatMap { lesson in
                lesson.steps.filter { $0.kind == .summary }.map {
                    Note(id: "\(lesson.id)/\($0.id)", lessonTitle: lesson.title, title: $0.title, body: $0.body)
                }
            }
            return notes.isEmpty ? nil : UnitNotes(id: unit.id, unitTitle: unit.title, notes: notes)
        }
    }
}

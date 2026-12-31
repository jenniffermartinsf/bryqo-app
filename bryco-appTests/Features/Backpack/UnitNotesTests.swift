import BryqoDomain
import Testing
@testable import bryco_app

@Suite("Unit notes")
struct UnitNotesTests {
    private func lesson(_ id: String) -> Lesson {
        Lesson(
            id: id, title: "Lição \(id)", subtitle: "", estimatedMinutes: 4, xpReward: 15, materialReward: "",
            steps: [
                LessonStep(id: "c", kind: .concept, title: "Conceito", body: ""),
                LessonStep(id: "s", kind: .summary, title: "Resumo \(id)", body: "Texto"),
            ]
        )
    }

    @Test("Only the summaries of finished lessons, and only units that have one")
    func finishedOnly() throws {
        let units = [
            LearningUnit(id: "u", title: "Lógica", subtitle: "", lessons: [lesson("a"), lesson("b")], track: .base),
            LearningUnit(id: "v", title: "Algoritmos", subtitle: "", lessons: [lesson("c")], track: .base),
        ]
        let notes = UnitNotes.list(units: units, completed: ["a"])

        #expect(notes.map(\.unitTitle) == ["Lógica"])
        #expect(notes.first?.notes.map(\.title) == ["Resumo a"])
        #expect(notes.first?.countText == "1 resumo salvo offline")
    }
}

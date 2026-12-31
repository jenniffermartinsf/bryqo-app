import BryqoDomain

/// Each unit is a work in the valley, and its lessons are the pieces: the ones done are standing and
/// the next one is being built.
struct ValleyProject: Equatable {
    let unitId: String
    let unitTitle: String
    let completedLessons: Int
    let totalLessons: Int
    /// `nil` once every lesson in the app is done.
    let nextLesson: Lesson?

    var percent: Int { totalLessons > 0 ? completedLessons * 100 / totalLessons : 0 }

    var name: String { Self.name(unitId: unitId, unitTitle: unitTitle) }

    /// The first unfinished unit of the track picked in Aprender. With that track done, the work comes
    /// from the next one with lessons left; with everything done, the valley shows the last one.
    static func current(
        units: [LearningUnit], selectedTrackId: String?, completed: Set<String>, allUnitsOpen: Bool
    ) -> ValleyProject? {
        let trackId = LessonUnlock.currentTrackId(
            units, selectedId: selectedTrackId, completed: completed, allUnitsOpen: allUnitsOpen
        )
        let pending = units.filter { unit in unit.lessons.contains { !completed.contains($0.id) } }
        guard let unit = pending.first(where: { $0.track.id == trackId }) ?? pending.first ?? units.last else {
            return nil
        }
        return ValleyProject(unit: unit, completed: completed)
    }

    /// The work a lesson is a piece of, even when another one is under way.
    static func containing(lessonId: String, units: [LearningUnit], completed: Set<String>) -> ValleyProject? {
        units.first { unit in unit.lessons.contains { $0.id == lessonId } }
            .map { ValleyProject(unit: $0, completed: completed) }
    }

    private init(unit: LearningUnit, completed: Set<String>) {
        self.init(
            unitId: unit.id,
            unitTitle: unit.title,
            completedLessons: unit.lessons.count { completed.contains($0.id) },
            totalLessons: unit.lessons.count,
            nextLesson: unit.lessons.first { !completed.contains($0.id) }
        )
    }

    init(unitId: String, unitTitle: String, completedLessons: Int, totalLessons: Int, nextLesson: Lesson?) {
        self.unitId = unitId
        self.unitTitle = unitTitle
        self.completedLessons = completedLessons
        self.totalLessons = totalLessons
        self.nextLesson = nextLesson
    }

    /// "à Grande Barragem", "ao Farol"; a work without a name of its own is just part of the valley.
    var nameWithTo: String {
        guard let name = Self.names[unitId] else { return "ao vale" }
        return name.hasPrefix("A ") ? "à \(name.dropFirst(2))" : "ao \(name.dropFirst(2))"
    }

    /// A unit that is new in the catalog goes by its own title.
    static func name(unitId: String, unitTitle: String) -> String {
        names[unitId] ?? unitTitle
    }

    private static let names = [
        "logica-programacao": "A Grande Barragem",
        "algoritmos": "A Ponte de Troncos",
        "big-o-notation": "A Torre de Vigia",
        "recursao": "O Moinho d'Água",
        "estrutura-de-dados": "O Celeiro",
        "matematica-discreta": "O Jardim de Pedras",
        "arquitetura-computadores": "A Oficina",
        "sistemas-operacionais": "A Casa das Máquinas",
        "internet-page-delivery": "O Correio do Vale",
        "redes-internet": "O Farol",
        "bancos-de-dados": "A Biblioteca",
        "engenharia-software": "A Vila do Vale",
    ]
}

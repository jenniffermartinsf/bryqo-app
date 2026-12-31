import BryqoDomain

/// How much of a unit's base is firm: the levels reached over all the ones it has.
struct UnitFirmness: Identifiable, Equatable {
    let id: String
    let name: String
    let firmLevels: Int
    let totalLevels: Int
    /// A concept of the unit has a review due.
    let needsReinforcement: Bool

    var progress: Double { Double(firmLevels) / Double(totalLevels) }
    var percent: Int { firmLevels * 100 / totalLevels }

    /// A unit joins the list with its first lesson done, and counts only the concepts with questions.
    static func list(
        units: [LearningUnit],
        completed: Set<String>,
        lessonsWithQuestions: Set<String>,
        mastery: [String: MasteryLevel],
        dueLessonIds: Set<String>
    ) -> [UnitFirmness] {
        units.compactMap { unit in
            let lessonIds = unit.lessons.map(\.id)
            let trainable = lessonIds.filter(lessonsWithQuestions.contains)
            guard !trainable.isEmpty, lessonIds.contains(where: completed.contains) else { return nil }
            return UnitFirmness(
                id: unit.id,
                name: ValleyProject.name(unitId: unit.id, unitTitle: unit.title),
                firmLevels: trainable.reduce(0) { $0 + (mastery[$1]?.rawValue ?? 0) },
                totalLevels: trainable.count * MasteryLevel.allCases.count,
                needsReinforcement: lessonIds.contains(where: dueLessonIds.contains)
            )
        }
    }
}

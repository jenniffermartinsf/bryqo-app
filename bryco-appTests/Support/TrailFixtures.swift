import BryqoDomain
@testable import bryco_app

/// Two base units (two lessons and one) and a second track with one unit.
enum TrailFixtures {
    static let engineering = Track(id: "engenharia", title: "Pensar como engenheiro", subtitle: "Decidir")

    static let units = [
        unit("u1", ["l1", "l2"]),
        unit("u2", ["l3"]),
        unit("e1", ["e1-l1"], track: engineering),
    ]

    static func unit(_ id: String, _ lessonIds: [String], track: Track = .base) -> LearningUnit {
        LearningUnit(
            id: id, title: "Unidade \(id)", subtitle: "",
            lessons: lessonIds.map { LessonFixtures.lesson(id: $0, steps: [LessonFixtures.conceptStep()]) }, track: track
        )
    }
}

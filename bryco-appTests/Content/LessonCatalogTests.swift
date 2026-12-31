import BryqoDomain
import Foundation
import Testing
@testable import bryco_app

@MainActor
@Suite("Lesson catalog")
struct LessonCatalogTests {

    @Test("The bundled catalog has every unit and lesson of the Android app")
    func bundledCatalog() {
        let catalog = LessonCatalog.bundled()
        let lessonsByTrack = Dictionary(grouping: catalog.units, by: \.track.id)
            .mapValues { $0.reduce(0) { $0 + $1.lessons.count } }

        #expect(catalog.units.count == 25)
        #expect(lessonsByTrack == ["base": 41, "engenharia": 28, "ia": 16])
        #expect(catalog.droppedIds.isEmpty)
    }

    @Test("A lesson with a broken step is dropped and reported, not the unit", arguments: [
        StepDTO(id: "s", kind: "singleChoice", title: "t", body: "b"),
        StepDTO(id: "s", kind: "hologram", title: "t", body: "b"),
        StepDTO(id: "s", kind: "singleChoice", title: "t", body: "b", exercise: ExerciseDTO(
            prompt: "?", options: [OptionDTO(id: "a", text: "A")], correctOptionIds: ["z"], explanation: "e"
        )),
        StepDTO(id: "s", kind: "binarySearch", title: "t", body: "b",
                binarySearch: BinarySearchDTO(intro: "i", array: [3, 1, 2], target: 2)),
    ])
    func brokenStep(step: StepDTO) {
        let mapped = LessonCatalog(catalog(version: 1, lessons: [lessonDTO(), lessonDTO("bad", steps: [step])]))

        #expect(mapped.units.first?.lessons.map(\.id) == ["ok"])
        #expect(mapped.droppedIds == ["bad"])
    }

    @Test("A lesson with an id or numbers the app can't use is dropped", arguments: [
        ("users/x", 15, 4),               // "/" in a Firestore document id is a path
        ("", 15, 4),
        ("..", 15, 4),
        ("__name__", 15, 4),
        (String(repeating: "x", count: 101), 15, 4),
        ("ok-id", Int.max, 4),            // would overflow the XP total
        ("ok-id", -5, 4),
        ("ok-id", 15, 0),
    ])
    func unusableLesson(id: String, xpReward: Int, minutes: Int) {
        #expect(lessonDTO(id, xpReward: xpReward, minutes: minutes).toDomain() == nil)
    }

    @Test("Units join the declared track and fall back to the base")
    func tracks() {
        let units = ["ia", nil, "sumiu"].enumerated().map { index, track in
            UnitDTO(id: "u\(index)", title: "U", subtitle: "s", lessons: [lessonDTO("l\(index)")], trackId: track)
        }
        let mapped = LessonCatalog(ContentCatalogDTO(
            version: 1, units: units, tracks: [TrackDTO(id: "ia", title: "Fundamentos de IA", subtitle: "s")]
        ))

        #expect(mapped.units.map(\.track.id) == ["ia", "base", "base"])
        #expect(mapped.units.first?.track.title == "Fundamentos de IA")
    }
}

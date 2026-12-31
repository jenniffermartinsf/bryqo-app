import BryqoDomain
import Testing
@testable import bryco_app

@MainActor
@Suite("Valley project")
struct ValleyProjectTests {
    private func project(track: String? = nil, completed: Set<String> = []) -> ValleyProject? {
        ValleyProject.current(
            units: TrailFixtures.units, selectedTrackId: track, completed: completed, allUnitsOpen: false
        )
    }

    @Test("The work is the first unfinished unit, and its next lesson is the one to open")
    func currentUnit() throws {
        let project = try #require(project(completed: ["l1"]))

        #expect(project.unitId == "u1")
        #expect(project.completedLessons == 1)
        #expect(project.percent == 50)
        #expect(project.nextLesson?.id == "l2")
    }

    @Test("The track picked in Aprender decides the work")
    func followsTrack() {
        #expect(project(track: "engenharia", completed: ["l1", "l2"])?.unitId == "e1")
    }

    @Test("With the track done, the work comes from the next one with lessons left")
    func movesToNextTrack() {
        #expect(project(completed: ["l1", "l2", "l3"])?.unitId == "e1")
    }

    @Test("With everything done, the valley shows the last work standing")
    func everythingDone() throws {
        let project = try #require(project(completed: ["l1", "l2", "l3", "e1-l1"]))

        #expect(project.nextLesson == nil)
        #expect(project.percent == 100)
    }

    @Test("Known units have a work's name; a new one uses its title")
    func names() {
        #expect(ValleyProject.name(unitId: "redes-internet", unitTitle: "Redes") == "O Farol")
        #expect(ValleyProject.name(unitId: "nova", unitTitle: "Nova") == "Nova")
    }

    @Test("A lesson belongs to its unit's work, even after the unit is done")
    func containingLesson() throws {
        let units = TrailFixtures.units
        let before = try #require(ValleyProject.containing(lessonId: "l2", units: units, completed: ["l1"]))
        let after = try #require(ValleyProject.containing(lessonId: "l2", units: units, completed: ["l1", "l2"]))

        #expect(before.percent == 50)
        #expect(after.unitId == "u1")
        #expect(after.percent == 100)
        #expect(ValleyProject.containing(lessonId: "sumiu", units: units, completed: []) == nil)
    }

    @Test("The work's name joins the sentence with its article", arguments: [
        ("logica-programacao", "à Grande Barragem"), ("redes-internet", "ao Farol"), ("nova", "ao vale"),
    ])
    func nameWithTo(unitId: String, expected: String) {
        let project = ValleyProject(
            unitId: unitId, unitTitle: "Nova", completedLessons: 0, totalLessons: 1, nextLesson: nil
        )
        #expect(project.nameWithTo == expected)
    }

    @Test("Firmness counts only started units and concepts with questions")
    func firmness() throws {
        let list = UnitFirmness.list(
            units: TrailFixtures.units, completed: ["l1"], lessonsWithQuestions: ["l1", "l2", "l3"],
            mastery: ["l1": .apply], dueLessonIds: ["l1"]
        )

        let unit = try #require(list.first)
        #expect(list.count == 1)
        #expect(unit.firmLevels == 2)
        #expect(unit.totalLevels == 6)
        #expect(unit.percent == 33)
        #expect(unit.needsReinforcement)
    }
}

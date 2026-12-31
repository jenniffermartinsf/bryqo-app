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
        #expect(project.progress == 0.5)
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
        #expect(project.progress == 1)
    }

    @Test("Known units have a work's name; a new one uses its title")
    func names() {
        #expect(ValleyProject.name(unitId: "redes-internet", unitTitle: "Redes") == "O Farol")
        #expect(ValleyProject.name(unitId: "nova", unitTitle: "Nova") == "Nova")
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

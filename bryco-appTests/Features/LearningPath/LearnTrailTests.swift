import BryqoDomain
import Foundation
import Testing
@testable import bryco_app

@MainActor
@Suite("Learn trail")
struct LearnTrailTests {
    private func trail(
        _ units: [LearningUnit] = TrailFixtures.units, track: String? = nil, completed: Set<String> = []
    ) -> LearnTrail {
        LearnTrail(units: units, selectedTrackId: track, completed: completed)
    }

    @Test("Someone new can only start the first lesson")
    func firstLesson() {
        let units = trail().units

        #expect(units.map(\.status) == [.active, .locked])
        #expect(units[0].lessonStatuses == [.available, .locked])
        #expect(units[0].currentIndex == 0)
        #expect(units[1].lessonStatuses == [.locked])
    }

    @Test("Finishing a unit opens the next one")
    func nextUnitOpens() {
        let trail = trail(completed: ["l1", "l2"])

        #expect(trail.units.map(\.status) == [.completed, .active])
        #expect(trail.units[0].progress == 1)
        #expect(trail.activeUnitId == "u2")
    }

    @Test("Brix waits on the lesson to start now")
    func currentStop() {
        #expect(trail().currentStop == TrailStop(unitId: "u1", index: 0))
        #expect(trail(completed: ["l1"]).currentStop == TrailStop(unitId: "u1", index: 1))
        #expect(trail(completed: ["l1", "l2"]).currentStop == TrailStop(unitId: "u2", index: 0))
    }

    @Test("With the track finished, he stays on the last lesson")
    func finishedTrack() throws {
        let last = try #require(trail().units.last)
        let all = Set(trail().units.flatMap { $0.unit.lessons.map(\.id) })

        #expect(trail(completed: all).currentStop == TrailStop(unitId: last.id, index: last.unit.lessons.count - 1))
    }

    @Test("A lesson is opened by the one before it, even in another unit")
    func stopBefore() throws {
        let second = try #require(trail().units.last?.unit.lessons.first)

        #expect(trail().stopBefore("l2") == TrailStop(unitId: "u1", index: 0))
        #expect(trail().stopBefore(second.id) == TrailStop(unitId: "u1", index: 1))
        #expect(trail().stopBefore("l1") == nil)
    }

    @Test("The lessons stay inside the river, in order, on any screen", arguments: [320, 402, 1024], 1...5)
    func riverStops(width: Int, count: Int) {
        let river = RiverShape(size: CGSize(width: CGFloat(width), height: 236), stops: count)
        let xs = (0..<count).map { river.stop(CGFloat($0)).x }

        #expect(xs == xs.sorted())
        #expect(xs.allSatisfy { $0 >= 40 && $0 <= CGFloat(width) - 40 })
        #expect(zip(xs, xs.dropFirst()).allSatisfy { $1 - $0 >= 50 })
    }

    @Test("Units are numbered inside their track")
    func numbering() {
        #expect(trail().units.map(\.number) == [1, 2])
        #expect(trail(track: "engenharia", completed: ["l1", "l2"]).units.map(\.number) == [1])
    }

    @Test("With a single track there is nothing to switch")
    func singleTrack() {
        #expect(!trail(Array(TrailFixtures.units.prefix(2))).canSwitchTrack)
        #expect(trail().canSwitchTrack)
    }

    @Test("The chosen track shows only its own units")
    func chosenTrack() {
        let trail = trail(track: "engenharia", completed: ["l1", "l2"])

        #expect(trail.currentTrack?.title == "Pensar como engenheiro")
        #expect(trail.units.map(\.id) == ["e1"])
    }

    @Test("A closed or missing choice falls back to the base", arguments: ["engenharia", "sumiu"])
    func fallsBackToBase(choice: String) {
        #expect(trail(track: choice).currentTrackId == Track.base.id)
    }

    @Test("Each track counts its own lessons and says how many are missing to open")
    func trackCounts() {
        let tracks = trail(completed: ["l1"]).tracks

        #expect(tracks.map(\.summary) == ["1 de 3 lições", "0 de 1 lição"])
        #expect(tracks.map(\.lessonsToOpen) == [0, 1])
    }

    @Test("Picking a track keeps it for the next launch; a closed one can't be picked")
    func pickTrack() throws {
        let store = try #require(UserDefaults(suiteName: "bryqo-track-\(UUID().uuidString)"))
        let state = BryqoAppState(inMemory: true, defaults: store)
        let other = try #require(state.learnTrail.tracks.last?.id)

        state.selectTrack(other)
        #expect(state.selectedTrackId == nil)

        let firstUnit = try #require(state.content.units.first)
        firstUnit.lessons.forEach { state.completeLesson($0) }
        state.selectTrack(other)

        #expect(state.learnTrail.currentTrackId == other)
        #expect(BryqoAppState(inMemory: true, defaults: store).selectedTrackId == other)
    }
}

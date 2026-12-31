import Testing
@testable import BryqoDomain

@Suite("Lesson unlock")
struct LessonUnlockTests {
    private let units = TestContent.units
    private let withTracks: [LearningUnit]

    init() {
        let ai = Track(id: "ia", title: "IA", subtitle: "")
        withTracks = TestContent.units + ["1", "2"].map {
            LearningUnit(id: "ai\($0)", title: "IA \($0)", subtitle: "", lessons: [TestContent.lesson("a\($0)")], track: ai)
        }
    }

    @Test("Only the first lesson starts unlocked")
    func start() {
        #expect(LessonUnlock.startableLessonIds(units, completed: []) == ["l1"])
    }

    @Test("Finishing a lesson opens the next one, and a unit opens the next unit")
    func inOrder() {
        #expect(LessonUnlock.newlyUnlocked(units, before: [], after: ["l1"]) == "l2")
        #expect(LessonUnlock.newlyUnlocked(units, before: ["l1"], after: ["l1", "l2"]) == "l3")
        #expect(LessonUnlock.newlyUnlocked(units, before: ["l1"], after: ["l1"]) == nil)
    }

    @Test("With every unit open, lessons still follow the order inside each one")
    func allOpen() {
        #expect(LessonUnlock.startableLessonIds(units, completed: [], allUnitsOpen: true) == ["l1", "l3"])
        #expect(LessonUnlock.newlyUnlocked(units, before: ["l1"], after: ["l1", "l2"], allUnitsOpen: true) == nil)
    }

    @Test("Another track opens after the first base unit, not the whole base")
    func trackOpening() {
        #expect(LessonUnlock.lessonsToOpenTrack(withTracks, trackId: "ia", completed: []) == 2)
        #expect(LessonUnlock.lessonsToOpenTrack(withTracks, trackId: "ia", completed: ["l1"]) == 1)
        #expect(LessonUnlock.startableLessonIds(withTracks, completed: ["l1"]) == ["l2"])
        #expect(LessonUnlock.startableLessonIds(withTracks, completed: ["l1", "l2"]) == ["l3", "a1"])
    }

    @Test("Each track unlocks its own units in order")
    func trackOrder() {
        let completed: Set = ["l1", "l2", "a1"]
        #expect(LessonUnlock.startableLessonIds(withTracks, completed: completed) == ["l3", "a2"])
        #expect(LessonUnlock.newlyUnlocked(withTracks, before: ["l1", "l2"], after: completed) == "a2")
    }

    @Test("A locked or missing choice falls back to the base")
    func currentTrack() {
        #expect(LessonUnlock.currentTrackId(withTracks, selectedId: "ia", completed: ["l1", "l2"]) == "ia")
        #expect(LessonUnlock.currentTrackId(withTracks, selectedId: "ia", completed: ["l1"]) == Track.base.id)
        #expect(LessonUnlock.currentTrackId(withTracks, selectedId: "sumiu", completed: []) == Track.base.id)
        #expect(LessonUnlock.currentTrackId([], selectedId: "ia", completed: []) == nil)
    }

    @Test("The base, and every track for experienced people, are always open")
    func alwaysOpen() {
        #expect(LessonUnlock.lessonsToOpenTrack(withTracks, trackId: Track.base.id, completed: []) == 0)
        #expect(LessonUnlock.lessonsToOpenTrack(withTracks, trackId: "ia", completed: [], allUnitsOpen: true) == 0)
    }
}

@Suite("Study plan")
struct StudyPlanTests {
    private let today = day("2026-12-22")
    /// 186 minutes.
    private let units = [
        LearningUnit(
            id: "u", title: "U", subtitle: "",
            lessons: (0..<46).map { TestContent.lesson("l\($0)") } + [TestContent.lesson("x", minutes: 2)]
        ),
    ]

    @Test("Leaves room for the daily training and rounds up", arguments: [
        (DailyGoal.casual, 93), (.regular, 27), (.serious, 16), (.intense, 11),
    ])
    func days(goal: DailyGoal, expected: Int) {
        #expect(StudyPlan(units: units, dailyGoal: goal, today: today).days == expected)
    }

    @Test("The finish date crosses the year")
    func finishDate() {
        #expect(StudyPlan(units: units, dailyGoal: .regular, today: today).finishDate == day("2027-01-18"))
    }

    @Test("An empty catalog doesn't break the plan")
    func empty() {
        let plan = StudyPlan(units: [], dailyGoal: .regular, today: today)
        #expect(plan.days == 0)
        #expect(plan.finishDate == today)
    }
}

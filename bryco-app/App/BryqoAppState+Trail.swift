import BryqoDomain

/// Where the learner is on the tracks: what Vale and Aprender show.
extension BryqoAppState {
    var opensAllUnits: Bool { profile?.opensAllUnits == true }

    var learnTrail: LearnTrail {
        LearnTrail(
            units: content.units, selectedTrackId: selectedTrackId,
            completed: progress.completedLessonIds, allUnitsOpen: opensAllUnits
        )
    }

    /// A closed track can't be picked.
    func selectTrack(_ id: String) {
        guard learnTrail.tracks.contains(where: { $0.id == id && !$0.isLocked }) else { return }
        selectedTrackId = id
    }

    var valleyProject: ValleyProject? {
        ValleyProject.current(
            units: content.units, selectedTrackId: selectedTrackId,
            completed: progress.completedLessonIds, allUnitsOpen: opensAllUnits
        )
    }

    func unitFirmness(lessonsWithQuestions: Set<String>) -> [UnitFirmness] {
        UnitFirmness.list(
            units: content.units, completed: progress.completedLessonIds, lessonsWithQuestions: lessonsWithQuestions,
            mastery: mastery, dueLessonIds: Set(dueReviews().map(\.id))
        )
    }
}

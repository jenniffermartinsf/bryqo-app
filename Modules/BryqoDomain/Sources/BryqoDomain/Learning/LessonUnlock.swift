/// Which lessons are open: in order inside the unit, and a unit only after the previous one of the
/// same track. Tracks other than the base open once its first unit is done, so a beginner doesn't
/// have to pick a path on day one. With `allUnitsOpen`, everything starts open.
public enum LessonUnlock {
    public static func canStart(_ lesson: Lesson, in unit: LearningUnit, completed: Set<String>) -> Bool {
        guard let index = unit.lessons.firstIndex(where: { $0.id == lesson.id }) else { return false }
        return index == 0 || completed.contains(unit.lessons[index - 1].id)
    }

    public static func isUnitOpen(
        _ units: [LearningUnit], at index: Int, completed: Set<String>, allUnitsOpen: Bool = false
    ) -> Bool {
        if allUnitsOpen { return true }
        let track = units[index].track
        if let previous = units[..<index].last(where: { $0.track.id == track.id }) {
            return previous.lessons.allSatisfy { completed.contains($0.id) }
        }
        return lessonsToOpenTrack(units, trackId: track.id, completed: completed) == 0
    }

    /// How many base lessons are still missing for the track to open; zero when it is open.
    public static func lessonsToOpenTrack(
        _ units: [LearningUnit], trackId: String, completed: Set<String>, allUnitsOpen: Bool = false
    ) -> Int {
        guard !allUnitsOpen, trackId != Track.base.id,
              let firstBaseUnit = units.first(where: { $0.track.id == Track.base.id }) else { return 0 }
        return firstBaseUnit.lessons.count { !completed.contains($0.id) }
    }

    /// The chosen track, or the first one if it no longer exists or is closed (another account, say).
    public static func currentTrackId(
        _ units: [LearningUnit], selectedId: String?, completed: Set<String>, allUnitsOpen: Bool = false
    ) -> String? {
        if let selectedId, units.contains(where: { $0.track.id == selectedId }),
           lessonsToOpenTrack(units, trackId: selectedId, completed: completed, allUnitsOpen: allUnitsOpen) == 0 {
            return selectedId
        }
        return units.first?.track.id
    }

    /// Lessons that can be opened now and aren't done yet, across every open unit.
    public static func startableLessonIds(
        _ units: [LearningUnit], completed: Set<String>, allUnitsOpen: Bool = false
    ) -> [String] {
        units.indices.filter { isUnitOpen(units, at: $0, completed: completed, allUnitsOpen: allUnitsOpen) }
            .flatMap { index in
                units[index].lessons
                    .filter { !completed.contains($0.id) && canStart($0, in: units[index], completed: completed) }
                    .map(\.id)
            }
    }

    /// The lesson a completion has just opened, for the map to reveal.
    public static func newlyUnlocked(
        _ units: [LearningUnit], before: Set<String>, after: Set<String>, allUnitsOpen: Bool = false
    ) -> String? {
        let startableBefore = Set(startableLessonIds(units, completed: before, allUnitsOpen: allUnitsOpen))
        return startableLessonIds(units, completed: after, allUnitsOpen: allUnitsOpen)
            .first { !startableBefore.contains($0) }
    }
}

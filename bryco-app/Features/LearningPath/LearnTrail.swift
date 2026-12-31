import BryqoDomain

/// A study path with how far along it is.
struct TrackProgress: Identifiable, Equatable {
    let id: String
    let title: String
    let subtitle: String
    let completedLessons: Int
    let totalLessons: Int
    /// How many base lessons are missing for it to open; zero when it is open.
    var lessonsToOpen = 0

    var isLocked: Bool { lessonsToOpen > 0 }
    var progress: Double { totalLessons == 0 ? 0 : Double(completedLessons) / Double(totalLessons) }
    var summary: String { "\(completedLessons) de \(totalLessons) \(totalLessons == 1 ? "lição" : "lições")" }
}

enum LessonStatus {
    case completed, available, locked

    var name: String {
        switch self {
        case .completed: "concluída"
        case .available: "disponível"
        case .locked: "bloqueada"
        }
    }
}

struct TrailUnit: Identifiable, Equatable {
    enum Status { case completed, active, locked }

    let unit: LearningUnit
    /// Its place in the track, from 1.
    let number: Int
    let status: Status
    /// One per lesson, in the same order.
    let lessonStatuses: [LessonStatus]

    var id: String { unit.id }
    var completedLessons: Int { lessonStatuses.count { $0 == .completed } }
    var progress: Double { unit.lessons.isEmpty ? 0 : Double(completedLessons) / Double(unit.lessons.count) }
    /// The lesson to start now: the first one open and not done yet.
    var currentIndex: Int? { lessonStatuses.firstIndex(of: .available) }
}

/// A lesson's place on the river.
struct TrailStop: Equatable {
    let unitId: String
    let index: Int
}

/// What Aprender shows: every track, and the units of the current one.
struct LearnTrail: Equatable {
    let tracks: [TrackProgress]
    let currentTrackId: String?
    let units: [TrailUnit]

    var currentTrack: TrackProgress? { tracks.first { $0.id == currentTrackId } }
    /// With a single track there is nothing to choose.
    var canSwitchTrack: Bool { tracks.count > 1 }
    /// The unit to finish first, in the same track.
    func unitBefore(_ unit: TrailUnit) -> TrailUnit? { units.first { $0.number == unit.number - 1 } }
    var activeUnitId: String? { units.first { $0.status == .active }?.id }

    /// Where Brix waits: on the lesson to start now or, with the track finished, on the last one.
    var currentStop: TrailStop? {
        if let active = units.first(where: { $0.status == .active }) {
            return TrailStop(unitId: active.id, index: active.currentIndex ?? 0)
        }
        guard let last = units.last(where: { $0.status == .completed }) ?? units.first else { return nil }
        return TrailStop(unitId: last.id, index: last.status == .completed ? last.unit.lessons.count - 1 : 0)
    }

    /// The lesson that opened this one: the one before it, even in the previous unit.
    func stopBefore(_ lessonId: String) -> TrailStop? {
        let stops = units.flatMap { unit in
            unit.unit.lessons.indices.map { TrailStop(unitId: unit.id, index: $0) }
        }
        let ids = units.flatMap { $0.unit.lessons.map(\.id) }
        guard let place = ids.firstIndex(of: lessonId), place > 0 else { return nil }
        return stops[place - 1]
    }

    init(units: [LearningUnit], selectedTrackId: String?, completed: Set<String>, allUnitsOpen: Bool = false) {
        let current = LessonUnlock.currentTrackId(
            units, selectedId: selectedTrackId, completed: completed, allUnitsOpen: allUnitsOpen
        )
        currentTrackId = current
        tracks = Self.tracks(units, completed: completed, allUnitsOpen: allUnitsOpen)
        // Numbered inside the track; whether they're open depends on the whole catalog.
        self.units = units.indices.filter { units[$0].track.id == current }.enumerated().map { position, index in
            let unit = units[index]
            let isOpen = LessonUnlock.isUnitOpen(units, at: index, completed: completed, allUnitsOpen: allUnitsOpen)
            let lessons: [LessonStatus] = unit.lessons.map { lesson in
                if completed.contains(lesson.id) { return .completed }
                return isOpen && LessonUnlock.canStart(lesson, in: unit, completed: completed) ? .available : .locked
            }
            return TrailUnit(
                unit: unit,
                number: position + 1,
                status: lessons.allSatisfy { $0 == .completed } ? .completed : isOpen ? .active : .locked,
                lessonStatuses: lessons
            )
        }
    }

    private static func tracks(
        _ units: [LearningUnit], completed: Set<String>, allUnitsOpen: Bool
    ) -> [TrackProgress] {
        var order: [Track] = []
        for unit in units where !order.contains(where: { $0.id == unit.track.id }) { order.append(unit.track) }
        return order.map { track in
            let lessons = units.filter { $0.track.id == track.id }.flatMap(\.lessons)
            return TrackProgress(
                id: track.id,
                title: track.title,
                subtitle: track.subtitle,
                completedLessons: lessons.count { completed.contains($0.id) },
                totalLessons: lessons.count,
                lessonsToOpen: LessonUnlock.lessonsToOpenTrack(
                    units, trackId: track.id, completed: completed, allUnitsOpen: allUnitsOpen
                )
            )
        }
    }
}

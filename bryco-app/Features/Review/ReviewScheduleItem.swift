import BryqoDomain
import Foundation

/// One row of the review schedule: a lesson and when it comes back for review.
nonisolated struct ReviewScheduleItem: Hashable, Sendable {
    let lessonId: String
    let title: String
    /// "Amanhã", "Em 6 dias".
    let when: String
    /// "Amanhã, 3 de nov.".
    let detail: String
    let isDue: Bool
    /// How strong the memory is, from 0 to 100.
    let strength: Int
}

/// The schedule split into what can be reviewed now and what comes later.
nonisolated struct ReviewSchedule: Equatable, Sendable {
    var dueNow: [ReviewScheduleItem] = []
    var upcoming: [ReviewScheduleItem] = []

    var isEmpty: Bool { dueNow.isEmpty && upcoming.isEmpty }

    /// Builds the schedule from SM-2 states. Pure, so `now` and `calendar` are injected for tests.
    static func make(
        from states: [ReviewState],
        lessonTitle: (String) -> String?,
        now: Date = Date(),
        calendar: Calendar = .current
    ) -> ReviewSchedule {
        var schedule = ReviewSchedule()
        for state in states.sorted(by: { $0.nextReviewAt < $1.nextReviewAt }) {
            guard let title = lessonTitle(state.lessonId) else { continue }
            let isDue = state.isDue(at: now)
            let when = isDue ? "Disponível agora" : relativeDay(state.nextReviewAt, now: now, calendar: calendar)
            let item = ReviewScheduleItem(
                lessonId: state.lessonId,
                title: title,
                when: when,
                detail: isDue ? when : "\(when), \(day(state.nextReviewAt))",
                isDue: isDue,
                strength: state.memoryStrength
            )
            if isDue { schedule.dueNow.append(item) } else { schedule.upcoming.append(item) }
        }
        return schedule
    }

    private static func relativeDay(_ date: Date, now: Date, calendar: Calendar) -> String {
        let days = calendar.dateComponents(
            [.day], from: calendar.startOfDay(for: now), to: calendar.startOfDay(for: date)
        ).day ?? 0
        return switch days {
        case ...0: "Hoje"
        case 1: "Amanhã"
        default: "Em \(days) dias"
        }
    }

    private static func day(_ date: Date) -> String {
        date.formatted(.dateTime.day().month(.abbreviated).locale(Locale(identifier: "pt_BR")))
    }
}

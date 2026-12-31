import BryqoDomain
import Foundation

/// Every review, split by how close it is, and what the top of the screen says about them.
struct ReviewAgenda: Equatable {
    enum Section: Int, CaseIterable {
        case now, laterToday, tomorrow, thisWeek, later

        var title: String {
            switch self {
            case .now: "Agora"
            case .laterToday: "Mais tarde hoje"
            case .tomorrow: "Amanhã"
            case .thisWeek: "Nos próximos dias"
            case .later: "Mais para frente"
            }
        }
    }

    struct Item: Identifiable, Equatable {
        let lesson: Lesson
        let unitTitle: String
        let section: Section
        /// "há 2 dias", "hoje às 20:00", "amanhã".
        let when: String
        /// Days until it's due: negative when it's late.
        let daysUntil: Int
        let strength: Int

        var id: String { lesson.id }
    }

    enum Summary: Equatable {
        case due(count: Int, minutes: Int, maxXp: Int, first: Lesson)
        case upToDate(next: Item)
        case empty
    }

    let items: [Item]
    let summary: Summary

    /// A review with questions has four of them; without, it's the whole lesson.
    private static let minutesWithQuestions = 2

    init(
        reviews: [ReviewState], units: [LearningUnit], lessonsWithQuestions: Set<String>,
        now: Date, calendar: Calendar = .current
    ) {
        let lessons = Dictionary(
            units.flatMap { unit in unit.lessons.map { ($0.id, (unit, $0)) } }, uniquingKeysWith: { first, _ in first }
        )
        // A lesson that left the catalog has nothing to open.
        let items = reviews.sorted { $0.nextReviewAt < $1.nextReviewAt }.compactMap { review -> Item? in
            guard let (unit, lesson) = lessons[review.lessonId] else { return nil }
            let days = calendar.dateComponents(
                [.day], from: calendar.startOfDay(for: now), to: calendar.startOfDay(for: review.nextReviewAt)
            ).day ?? 0
            let section: Section = if review.isDue(at: now) {
                .now
            } else {
                switch days {
                case ...0: .laterToday
                case 1: .tomorrow
                case ..<7: .thisWeek
                default: .later
                }
            }
            return Item(
                lesson: lesson, unitTitle: unit.title, section: section,
                when: Self.when(review.nextReviewAt, days: days, isDue: section == .now, calendar: calendar),
                daysUntil: days, strength: review.memoryStrength
            )
        }
        self.items = items
        let due = items.filter { $0.section == .now }
        summary = if let first = due.first {
            .due(
                count: due.count,
                minutes: due.reduce(0) {
                    $0 + (lessonsWithQuestions.contains($1.id) ? Self.minutesWithQuestions : $1.lesson.estimatedMinutes)
                },
                maxXp: due.count * GamificationRules.reviewXp, first: first.lesson
            )
        } else if let next = items.first {
            .upToDate(next: next)
        } else {
            .empty
        }
    }

    private static func when(_ date: Date, days: Int, isDue: Bool, calendar: Calendar) -> String {
        if isDue { return days == 0 ? "para hoje" : days == -1 ? "há 1 dia" : "há \(-days) dias" }
        var style = Date.FormatStyle(locale: Locale(identifier: "pt_BR"), calendar: calendar, timeZone: calendar.timeZone)
        switch days {
        case ...0:
            style = style.hour(.twoDigits(amPM: .omitted)).minute(.twoDigits)
            return "hoje às \(date.formatted(style))"
        case 1: return "amanhã"
        default: return "em \(date.formatted(style.day().month(.wide)))"
        }
    }
}

import BryqoDomain
import Foundation
import Testing
@testable import bryco_app

@MainActor
@Suite("Review agenda")
struct ReviewAgendaTests {
    private let calendar: Calendar = {
        var calendar = Calendar(identifier: .gregorian)
        calendar.timeZone = TimeZone(identifier: "America/Sao_Paulo")!
        return calendar
    }()
    private let lessons = Array(BryqoContent.allUnits.flatMap(\.lessons).prefix(6))

    /// A moment of December 2026; the agenda is read on the 15th, at noon.
    private func at(_ day: Int, _ hour: Int = 9, _ minute: Int = 0) -> Date {
        calendar.date(from: DateComponents(year: 2026, month: 12, day: day, hour: hour, minute: minute))!
    }

    private func agenda(_ reviews: [(Lesson, Date)], withQuestions: Set<String> = []) -> ReviewAgenda {
        ReviewAgenda(
            reviews: reviews.map { ReviewState(lessonId: $0.0.id, nextReviewAt: $0.1) }, units: BryqoContent.allUnits,
            lessonsWithQuestions: withQuestions, now: at(15, 12), calendar: calendar
        )
    }

    @Test("Reviews are grouped by day, the closest first")
    func groups() {
        let dates = [at(13), at(15), at(15, 20), at(16, 0, 10), at(21), at(22)]
        let items = agenda(Array(zip(lessons, dates).reversed())).items
        #expect(items.map(\.lesson) == lessons)
        #expect(items.map(\.section) == [.now, .now, .laterToday, .tomorrow, .thisWeek, .later])
        #expect(items.map(\.daysUntil) == [-2, 0, 0, 1, 6, 7])
        #expect(items.map(\.when) == [
            "há 2 dias", "para hoje", "hoje às 20:00", "amanhã", "em 21 de dezembro", "em 22 de dezembro",
        ])
    }

    @Test("The summary adds up what is due and starts with the oldest")
    func due() {
        let summary = agenda(
            [(lessons[1], at(15)), (lessons[0], at(13)), (lessons[2], at(16))], withQuestions: [lessons[0].id]
        ).summary
        #expect(summary == .due(count: 2, minutes: 2 + lessons[1].estimatedMinutes, maxXp: 10, first: lessons[0]))
    }

    @Test("With nothing due, the summary tells the next one")
    func upToDate() throws {
        let agenda = agenda([(lessons[1], at(20)), (lessons[0], at(16))])
        #expect(agenda.summary == .upToDate(next: try #require(agenda.items.first)))
        #expect(agenda.items.first?.lesson == lessons[0])
    }

    @Test("Lessons that left the catalog are ignored")
    func unknownLesson() {
        let agenda = agenda([(LessonFixtures.standardLesson(), at(13))])
        #expect(agenda.summary == .empty)
        #expect(agenda.items.isEmpty)
    }
}

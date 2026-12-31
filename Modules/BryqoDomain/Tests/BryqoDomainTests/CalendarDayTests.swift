import Foundation
import Testing
@testable import BryqoDomain

@Suite("CalendarDay")
struct CalendarDayTests {
    @Test("Reads and writes ISO days")
    func iso() {
        #expect(CalendarDay(iso: "2026-12-04")?.iso == "2026-12-04")
        #expect(CalendarDay(iso: "2028-02-29") != nil)
    }

    @Test("Refuses what isn't a day", arguments: [
        "", "2026-12", "2026-13-01", "2026-02-29", "2026-1-1", "26-01-01", "2026-12-04T10:00", "abcd-ef-gh", "2026-00-10",
    ])
    func invalid(text: String) {
        #expect(CalendarDay(iso: text) == nil)
    }

    @Test("Adding days crosses months, years and leap days")
    func addingDays() {
        #expect(day("2026-12-31").adding(days: 1) == day("2027-01-01"))
        #expect(day("2028-03-01").adding(days: -1) == day("2028-02-29"))
        #expect(day("2028-02-29").adding(years: 1) == day("2029-02-28"))
    }

    @Test("The day is the one of the person, not of UTC")
    func timeZone() {
        let lateNight = at("2026-12-20", 23)
        #expect(CalendarDay(lateNight, in: saoPaulo) == day("2026-12-20"))
        #expect(CalendarDay(lateNight, in: .gmt) == day("2026-12-21"))
    }

    @Test("Days are ordered by year, month and day")
    func order() {
        #expect([day("2027-01-01"), day("2026-12-31"), day("2026-02-28")].sorted().map(\.iso)
            == ["2026-02-28", "2026-12-31", "2027-01-01"])
    }
}

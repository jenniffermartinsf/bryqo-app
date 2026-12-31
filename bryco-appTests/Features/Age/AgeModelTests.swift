import BryqoDomain
import Foundation
import Testing
@testable import bryco_app

@MainActor
@Suite("Age")
struct AgeModelTests {
    private let state = BryqoAppState(inMemory: true)

    private func makeModel() -> AgeModel {
        AgeModel(today: { CalendarDay(iso: "2026-12-31")! }) { [state] in state.ageCheck = $0 }
    }

    @Test("The slashes come by themselves, and what is missing stays on screen", arguments: [
        ("", "", "dd/mm/aaaa"), ("0", "0", "d/mm/aaaa"), ("03", "03", "/mm/aaaa"), ("030", "03/0", "m/aaaa"),
        ("0305", "03/05", "/aaaa"), ("030520", "03/05/20", "aa"), ("030520019", "03/05/2001", ""),
        ("a3-5", "35", "/mm/aaaa"),
    ])
    func mask(typed: String, shown: String, missing: String) {
        let model = makeModel()
        model.digits = typed
        #expect(model.typedDate == shown)
        #expect(model.missingDate == missing)
    }

    @Test("An adult goes on at once, and the date is not kept", arguments: ["03052001", "31122008"])
    func adult(date: String) {
        let model = makeModel()
        model.digits = date
        model.submit()

        #expect(state.ageCheck == .adult)
        #expect(state.isAdult)
        #expect(model.digits.isEmpty)
    }

    @Test("Someone under 18 checks the date before the app closes")
    func underage() {
        let model = makeModel()
        model.digits = "01012009"
        model.submit()

        #expect(state.ageCheck == .pending)
        #expect(model.confirming?.fullText == "1º de janeiro de 2009")
        model.fixDate()
        model.confirmDate()
        #expect(state.ageCheck == .pending, "Fixing the date must not answer")

        model.submit()
        model.confirmDate()
        #expect(state.ageCheck == .underage)
        #expect(!state.isAdult)
    }

    @Test("A date that can't be a birth date shows an error until it changes", arguments: ["31022000", "01012030", "01011800"])
    func invalid(date: String) {
        let model = makeModel()
        model.digits = date
        model.submit()

        #expect(model.isInvalid)
        #expect(state.ageCheck == .pending)
        model.digits = "3"
        #expect(!model.isInvalid)
    }

    @Test("An unfinished date can't be sent")
    func incomplete() {
        let model = makeModel()
        model.digits = "0305"
        model.submit()

        #expect(!model.isComplete)
        #expect(!model.isInvalid)
        #expect(state.ageCheck == .pending)
    }

    @Test("The answer survives closing the app")
    func persisted() {
        state.ageCheck = .adult
        #expect(BryqoAppState(inMemory: true, defaults: state.defaults).ageCheck == .adult)
        #expect(BryqoAppState(inMemory: true).ageCheck == .pending)
    }
}

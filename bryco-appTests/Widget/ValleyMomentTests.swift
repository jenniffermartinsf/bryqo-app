import Testing
@testable import bryco_app

/// The same cases as the Android widget.
@MainActor
@Suite("Widget moment")
struct ValleyMomentTests {
    private func state(days: Int = 3, atRisk: Bool = false, xp: Int = 0, due: Int = 0) -> WidgetState {
        .progress(WidgetProgress(streakDays: days, isStreakAtRisk: atRisk, dailyXp: xp, goalXp: 30, dueReviews: due))
    }

    @Test("Any XP lays a log and the last one waits for the goal", arguments: zip(
        [0, 1, 15, 29, 30, 80], [0, 1, 2, 3, 4, 4]
    ))
    func logs(xp: Int, logs: Int) {
        #expect(ValleyMoment(state(xp: xp), hour: 9).logs == logs)
    }

    @Test("The number is hollow until today is secured")
    func hollowNumber() {
        #expect(!ValleyMoment(state(atRisk: true), hour: 9).isNumberSolid)
        #expect(ValleyMoment(state(atRisk: false), hour: 9).isNumberSolid)
    }

    @Test("A streak that has not started invites to day one")
    func dayOne() {
        let moment = ValleyMoment(state(days: 0), hour: 9)
        #expect(moment.number == 1)
        #expect(!moment.isNumberSolid)
        #expect(moment.line == .firstLog)
        #expect(moment.daysLabel == "dia um")
        #expect(ValleyMoment(.notStarted, hour: 9).line == .start)
    }

    @Test("Reviews are offered and the tap opens them")
    func reviews() {
        let moment = ValleyMoment(state(atRisk: true, due: 5), hour: 9)
        #expect(moment.phrase == "5 revisões esperando")
        #expect(moment.deepLink == .review)
        #expect(ValleyMoment(state(xp: 10), hour: 9).deepLink == .learn)
    }

    @Test("In the evening a streak at risk comes first and opens a lesson")
    func lastCall() {
        // Reviews reached the goal, but they don't keep the streak.
        let moment = ValleyMoment(state(atRisk: true, xp: 30, due: 5), hour: 20)
        #expect(moment.line == .lastCall)
        #expect(moment.pose == .worried)
        #expect(moment.deepLink == .learn)
    }

    @Test("A finished dam celebrates")
    func done() {
        let moment = ValleyMoment(state(xp: 30), hour: 20)
        #expect(moment.line == .done)
        #expect(moment.pose == .happy)
    }

    @Test("VoiceOver hears in numbers what the scene draws")
    func spoken() {
        let state = state(days: 1, xp: 20)
        #expect(ValleyMoment(state, hour: 9).spoken(state)
            == "Sequência de dias: 1. Hoje: 20 de 30 XP. Faltam 10 XP para a barragem")
    }
}

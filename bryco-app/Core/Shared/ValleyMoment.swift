import Foundation

/// What the widget's scene shows now, with no drawing in it: the dam grows with the day's XP and
/// lifts Brix, and the sky follows the clock. The same rules as the Android widget.
struct ValleyMoment: Equatable {
    static let logCount = 4
    private static let evening = 18

    enum Pose: Equatable { case happy, neutral, worried }

    /// Brix says one thing at a time: the most useful one now.
    enum Line: Equatable {
        case start, done, lastCall, firstLog
        case reviews(Int)
        case keepBuilding(missingXp: Int)
    }

    /// The giant number: the streak, or 1 when it is about to begin.
    let number: Int
    let hasStreak: Bool
    /// Filled when today is safe; hollow while there is still a lesson to do.
    let isNumberSolid: Bool
    /// Logs in place, from 0 to `logCount`.
    let logs: Int
    let pose: Pose
    let line: Line
    /// 0 to 24, for the sky.
    let hour: Double

    init(_ state: WidgetState, hour: Double) {
        self.hour = hour
        guard case .progress(let progress) = state else {
            (number, hasStreak, isNumberSolid, logs, pose, line) = (1, false, false, 0, .neutral, .start)
            return
        }
        let isLastCall = progress.isStreakAtRisk && hour >= Double(Self.evening)
        number = max(1, progress.streakDays)
        hasStreak = progress.streakDays > 0
        isNumberSolid = hasStreak && !progress.isStreakAtRisk
        logs = Self.logs(for: progress.goalFraction)
        pose = if isLastCall { .worried } else if progress.hasReachedGoal { .happy } else { .neutral }
        // Before everything else: reviews can reach the goal, but only a lesson keeps the streak.
        line = if isLastCall {
            .lastCall
        } else if progress.hasReachedGoal {
            .done
        } else if progress.dueReviews > 0 {
            .reviews(progress.dueReviews)
        } else if progress.dailyXp == 0 {
            .firstLog
        } else {
            .keepBuilding(missingXp: progress.goalXp - progress.dailyXp)
        }
    }

    /// Any XP lays a log; the last one waits for the goal.
    private static func logs(for fraction: Double) -> Int {
        fraction >= 1 ? logCount : min(logCount - 1, Int((fraction * Double(logCount)).rounded(.up)))
    }

    /// The tap opens what the line asks for.
    var deepLink: BryqoDeepLink {
        if case .reviews = line { .review } else { .learn }
    }

    var daysLabel: String {
        guard hasStreak else { return "dia um" }
        return number == 1 ? "dia seguido" : "dias seguidos"
    }

    var phrase: String {
        switch line {
        case .start: "O Brix está te esperando"
        case .firstLog: "Bora pôr o primeiro tronco?"
        case .keepBuilding(let missingXp): "Faltam \(missingXp) XP para a barragem"
        case .lastCall: "Um treino salva sua sequência"
        case .done: "Barragem pronta. Até amanhã!"
        case .reviews(let count): count == 1 ? "1 revisão esperando" : "\(count) revisões esperando"
        }
    }

    /// For VoiceOver: what the scene only draws is said in numbers.
    func spoken(_ state: WidgetState) -> String {
        guard case .progress(let progress) = state else { return "\(daysLabel). \(phrase)" }
        return "Sequência de dias: \(progress.streakDays). "
            + "Hoje: \(progress.dailyXp) de \(progress.goalXp) XP. \(phrase)"
    }
}

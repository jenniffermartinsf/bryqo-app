/// The plan shown at the end of the onboarding. It comes from the catalog and the chosen goal: a
/// promise the person can check, not an advertising number.
public struct StudyPlan: Equatable, Sendable {
    /// Part of the daily goal that goes to training; the rest is new lessons.
    public static let trainingMinutes = 3

    public let days: Int
    public let finishDate: CalendarDay

    public init(units: [LearningUnit], dailyGoal: DailyGoal, today: CalendarDay) {
        let totalMinutes = units.flatMap(\.lessons).reduce(0) { $0 + $1.estimatedMinutes }
        let lessonMinutesPerDay = dailyGoal.minutes - Self.trainingMinutes
        days = (totalMinutes + lessonMinutesPerDay - 1) / lessonMinutesPerDay
        finishDate = today.adding(days: days)
    }
}

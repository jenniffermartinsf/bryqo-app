/// Daily goal picked in the onboarding: minutes a day become an XP goal.
public enum DailyGoal: CaseIterable, Codable, Sendable {
    case casual, regular, serious, intense

    public init(minutes: Int?) {
        switch minutes ?? Self.regular.minutes {
        case 5: self = .casual
        case 10: self = .regular
        case 15: self = .serious
        default: self = .intense
        }
    }

    public var minutes: Int {
        switch self {
        case .casual: 5
        case .regular: 10
        case .serious: 15
        case .intense: 20
        }
    }

    public var xp: Int {
        switch self {
        case .casual: 15
        case .regular: 30
        case .serious: 50
        case .intense: 75
        }
    }

    public var title: String {
        switch self {
        case .casual: "Casual"
        case .regular: "Regular"
        case .serious: "Sério"
        case .intense: "Intenso"
        }
    }
}

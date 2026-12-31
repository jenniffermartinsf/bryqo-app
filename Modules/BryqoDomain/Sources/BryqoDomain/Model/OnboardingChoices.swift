/// Experience level picked in the onboarding. The raw value is what the profile stores: it stays
/// the same when the text on screen changes, and the Android app reads it too.
public enum Experience: String, CaseIterable, Codable, Sendable {
    case neverCoded = "never_coded"
    case learning
    case knowsBasics = "knows_basics"
    case worksInTech = "works_in_tech"

    /// Someone who already knows the basics picks where to start instead of following the order.
    public var opensAllUnits: Bool { self == .knowsBasics || self == .worksInTech }
}

/// Goal picked in the onboarding. As in `Experience`, the raw value is what is stored.
public enum LearningGoal: String, CaseIterable, Codable, Sendable {
    case solidFoundation = "solid_foundation"
    case interviews
    case fillGaps = "fill_gaps"
    case reviewFundamentals = "review_fundamentals"
}

/// What held the person back so far. Stays on the device and picks what the app says first.
public enum LearningObstacle: String, CaseIterable, Codable, Sendable {
    case cantDoAlone = "cant_do_alone"
    case keepsStopping = "keeps_stopping"
    case forgets
    case notStarted = "not_started"
}

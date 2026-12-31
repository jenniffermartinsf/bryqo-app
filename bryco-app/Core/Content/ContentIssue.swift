/// A content problem worth telling the team about (never shown to the user).
nonisolated enum ContentIssue: Equatable, Sendable {
    /// The fetch failed for a reason only the team can fix, after `attempts` tries.
    case fetchFailed(ContentFile, NetworkFailure, attempts: Int)
    /// The file decoded, but these items were invalid and dropped.
    case itemsDropped(ContentFile, [String])

    var code: String {
        switch self {
        case .fetchFailed(_, let failure, _): "fetch_\(failure.code)"
        case .itemsDropped: "items_dropped"
        }
    }

    var details: String {
        switch self {
        case .fetchFailed(let file, let failure, let attempts):
            "\(file.name): \(failure.code) after \(attempts) attempt(s)"
        case .itemsDropped(let file, let ids):
            "\(file.name): \(ids.count) item(s) dropped: \(ids.joined(separator: ", "))"
        }
    }
}

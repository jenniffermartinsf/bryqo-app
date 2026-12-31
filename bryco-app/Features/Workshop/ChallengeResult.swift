import BryqoDomain

enum ChallengeOutcome {
    case solved
    /// The person asked to see the solution.
    case revealed
    /// Built the right code on the day the solution was seen: it doesn't count yet.
    case copied
}

struct ChallengeResult: Equatable {
    let challenge: Challenge
    let code: [PlacedBlock]
    let outcome: ChallengeOutcome
    let xp: Int

    var title: String {
        switch outcome {
        case .solved: "Seu código funciona!"
        case .revealed: "Uma solução possível"
        case .copied: "Isso mesmo!"
        }
    }

    /// The whole function, as text.
    var pseudocode: String {
        let body = challenge.program(code).map { String(repeating: "    ", count: $0.indent + 1) + $0.text }
        return ([challenge.function.header] + body).joined(separator: "\n")
    }
}

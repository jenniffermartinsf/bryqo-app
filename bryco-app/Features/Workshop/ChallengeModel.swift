import BryqoDomain
import Observation

/// A challenge being solved, opened from the workshop or at the end of the daily training.
@Observable
final class ChallengeModel {
    enum Phase: Equatable {
        case loading
        /// It left the content or hasn't opened yet.
        case unavailable
        case building
        case done(ChallengeResult)
    }

    private(set) var phase = Phase.loading
    private(set) var workspace: Workspace?
    /// Every block, in the tray's order; the ones in use stay here.
    private(set) var tray: [CodeBlock] = []
    private(set) var runResult: RunResult?
    private(set) var isRunning = false
    private(set) var canSeeHint = false
    private(set) var canSeeSolution = false
    private(set) var isHintVisible = false

    @ObservationIgnored private let appState: BryqoAppState
    @ObservationIgnored private let challengeId: String

    init(appState: BryqoAppState, challengeId: String) {
        self.appState = appState
        self.challengeId = challengeId
    }

    /// The line to highlight, when the last run points to one.
    var problemLine: Int? {
        switch runResult {
        case .notReady(.emptyProgram, _), .passed, .wrong, nil: nil
        case .notReady(_, let line), .crashed(_, _, let line): line
        }
    }

    func open() async {
        guard phase == .loading else { return }
        _ = await appState.content.challenges()
        guard phase == .loading else { return }
        guard let item = appState.workshop.items.first(where: { $0.id == challengeId }), item.status != .locked else {
            phase = .unavailable
            return
        }
        workspace = Workspace(challenge: item.challenge, draft: appState.challengeDrafts[challengeId] ?? [])
        // Always shuffled the same way: opening it again doesn't move the blocks around.
        var random = StableGenerator(seed: challengeId)
        tray = item.challenge.blocks.shuffled(using: &random)
        let progress = appState.challengeProgress[challengeId]
        canSeeHint = progress?.canSeeHint ?? false
        canSeeSolution = progress?.canSeeSolution ?? false
        phase = .building
    }

    /// Changing the code clears the last result, which no longer applies.
    func edit(_ change: (inout Workspace) -> Void) {
        guard phase == .building, !isRunning, var edited = workspace else { return }
        let before = edited.lines
        change(&edited)
        workspace = edited
        appState.challengeDrafts[challengeId] = edited.lines
        if edited.lines != before { runResult = nil }
    }

    func showHint() {
        isHintVisible = true
    }

    func run() async {
        guard phase == .building, !isRunning, let workspace else { return }
        // Before running: a second tap doesn't count as another attempt.
        isRunning = true
        let result = await ChallengeRunner.run(workspace.challenge, placed: workspace.lines)
        isRunning = false
        switch result {
        case .passed:
            let xp = appState.solveChallenge(challengeId)
            finish(workspace.challenge, code: workspace.lines, outcome: xp == nil ? .copied : .solved, xp: xp ?? 0)
        case .notReady:
            runResult = result
        case .wrong, .crashed:
            let progress = appState.failChallenge(challengeId)
            canSeeHint = progress.canSeeHint
            canSeeSolution = progress.canSeeSolution
            runResult = result
        }
    }

    func reveal() {
        guard phase == .building, canSeeSolution, !isRunning, let challenge = workspace?.challenge else { return }
        appState.revealChallenge(challengeId)
        finish(challenge, code: challenge.solution, outcome: .revealed, xp: 0)
    }

    private func finish(_ challenge: Challenge, code: [PlacedBlock], outcome: ChallengeOutcome, xp: Int) {
        appState.challengeDrafts[challengeId] = nil
        phase = .done(ChallengeResult(challenge: challenge, code: code, outcome: outcome, xp: xp))
    }
}

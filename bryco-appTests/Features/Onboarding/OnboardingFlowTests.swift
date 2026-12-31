import BryqoDomain
import Foundation
import Testing
@testable import bryco_app

/// Covers the *outcome* of onboarding — the profile that `completeOnboarding` writes and the
/// profile-derived values the rest of the app reads. The steps are in `OnboardingStepsTests`.
@MainActor
@Suite("Onboarding outcome", .tags(.gamification))
struct OnboardingFlowTests {

    private func makeState() -> BryqoAppState { BryqoAppState(inMemory: true) }

    @Test("Completing onboarding stores the profile and flips the completed flag")
    func completingStoresProfile() {
        let state = makeState()
        #expect(state.hasCompletedOnboarding == false)

        state.completeOnboarding(
            displayName: "Jenniffer",
            experience: .knowsBasics,
            goal: .interviews,
            dailyGoal: .serious
        )

        #expect(state.hasCompletedOnboarding)
        #expect(state.profile?.displayName == "Jenniffer")
        #expect(state.profile?.experience == "knows_basics")
        #expect(state.profile?.goal == "interviews")
        #expect(state.profile?.dailyGoalMinutes == 15)
    }

    @Test("What held the person back stays on the device, until the onboarding starts over")
    func obstacleIsKept() throws {
        let store = try #require(UserDefaults(suiteName: "bryqo-obstacle-\(UUID().uuidString)"))
        let state = BryqoAppState(inMemory: true, defaults: store)
        state.completeOnboarding(
            displayName: "Ana", experience: .learning, goal: .interviews, obstacle: .forgets, dailyGoal: .regular
        )
        #expect(BryqoAppState(inMemory: true, defaults: store).learningObstacle == .forgets)

        state.resetOnboarding()
        #expect(BryqoAppState(inMemory: true, defaults: store).learningObstacle == nil)
    }

    @Test("A blank name falls back to \"construtor\"", arguments: ["", "   ", "\n\t"])
    func blankNameFallsBack(rawName: String) {
        let state = makeState()

        state.completeOnboarding(displayName: rawName, experience: .neverCoded, goal: .solidFoundation, dailyGoal: .regular)

        #expect(state.profile?.displayName == "construtor")
    }

    @Test("Resetting onboarding clears the profile")
    func resetClearsProfile() {
        let state = makeState()
        state.completeOnboarding(displayName: "Ana", experience: .neverCoded, goal: .solidFoundation, dailyGoal: .regular)
        #expect(state.hasCompletedOnboarding)

        state.resetOnboarding()

        #expect(state.hasCompletedOnboarding == false)
        #expect(state.profile == nil)
    }

    @Test("The daily goal tier maps the chosen minutes", arguments: [
        (5, "Casual"), (10, "Regular"), (15, "Sério"), (20, "Intenso")
    ])
    func dailyGoalTierLabel(minutes: Int, tier: String) {
        let state = makeState()
        state.completeOnboarding(displayName: "Ana", experience: .neverCoded, goal: .solidFoundation, dailyGoal: DailyGoal(minutes: minutes))

        #expect(state.dailyGoal.title == tier)
    }

    @Test("Daily goal progress is XP earned over the tier goal, capped at 100%")
    func dailyGoalProgressIsCapped() {
        let state = makeState()
        state.completeOnboarding(displayName: "Ana", experience: .neverCoded, goal: .solidFoundation, dailyGoal: .regular) // goal = 30 XP

        state.progress.dailyXpEarned = 15
        #expect(abs(state.dailyGoalProgress - 0.5) < 0.0001)

        state.progress.dailyXpEarned = 90
        #expect(state.dailyGoalProgress == 1.0)
    }
}

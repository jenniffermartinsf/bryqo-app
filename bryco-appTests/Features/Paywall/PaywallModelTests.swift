import BryqoDomain
import Foundation
import Testing
@testable import bryco_app

@MainActor
@Suite("Paywall model")
struct PaywallModelTests {
    private let store = FakeSubscriptionStore()
    private let appState: BryqoAppState
    private let model: PaywallModel

    init() {
        appState = BryqoAppState(inMemory: true, subscriptionStore: store)
        model = PaywallModel(appState: appState, celebration: .zero)
    }

    private func createProfile(goal: LearningGoal) {
        appState.profile = OnboardingProfile(
            displayName: "Ana", experience: "", goal: goal.rawValue, dailyGoalMinutes: 10, accountCreatedDate: .now
        )
    }

    @Test("The annual plan comes selected, and buying uses the chosen one")
    func buysTheSelectedPlan() async {
        await model.appeared()
        #expect(model.selected == .annual)

        model.selected = .monthly
        await model.subscribe()

        #expect(store.calls == ["plans", "purchase:monthly"])
        #expect(model.buttonState == .success)
        #expect(appState.isSubscribed == true)
    }

    @Test("Coming back from \"Minha conta\" doesn't load the prices again")
    func loadsOnce() async {
        await model.appeared()
        await model.appeared()
        #expect(store.calls == ["plans"])
    }

    @Test("Without prices nothing can be bought until a retry works")
    func unavailable() async {
        let plans = store.plans
        store.plans = nil
        await model.appeared()
        #expect(model.plans == .unavailable)
        #expect(model.terms == nil)
        await model.subscribe()
        #expect(store.calls == ["plans"])

        store.plans = plans
        await model.loadPlans()
        #expect(model.canSubscribe)
    }

    @Test("Giving up is not an error, but a refused payment is")
    func failures() async {
        await model.appeared()
        store.purchaseResult = .cancelled
        await model.subscribe()
        #expect(model.message == nil)
        #expect(model.failureCount == 0)

        store.purchaseResult = .failed
        await model.subscribe()
        #expect(model.message == .purchaseFailed)
        #expect(model.buttonState == .error)
        #expect(model.failureCount == 1)
        #expect(appState.isSubscribed == false)
    }

    @Test("Restoring explains what happened")
    func restore() async {
        await model.restore()
        #expect(model.message == .nothingToRestore)

        store.restoreResult = .failed
        await model.restore()
        #expect(model.message == .restoreFailed)

        store.restoreResult = .restored
        await model.restore()
        #expect(model.message == .restored)
        #expect(appState.isSubscribed == true)
    }

    @Test("A pending or active subscription can't be bought again")
    func cannotBuyTwice() async {
        await model.appeared()
        store.purchaseResult = .pending
        await model.subscribe()
        #expect(model.isPending)
        #expect(!model.canSubscribe)
        #expect(appState.isSubscribed == false)

        store.status = .active(period: .annual, until: nil, willRenew: true)
        #expect(!model.canSubscribe)
    }

    @Test("The first of three benefits answers what held the person back", arguments: [
        (LearningObstacle?.none, PaywallBenefit.challenges),
        (.cantDoAlone, .challenges),
        (.keepsStopping, .dailyTraining),
        (.forgets, .reviews),
        (.notStarted, .fundamentals),
    ])
    func benefits(obstacle: LearningObstacle?, first: PaywallBenefit) {
        let benefits = PaywallBenefit.order(for: obstacle)
        #expect(benefits.first == first)
        #expect(Set(benefits).count == 3)
    }

    @Test("The title follows the goal, and works without a name")
    func title() {
        #expect(model.title == "Sua base começa hoje.")
        createProfile(goal: .interviews)
        #expect(model.title == "Ana, chegue à entrevista com a base firme.")
    }

    @Test("Someone whose subscription ended sees what they already built")
    func expired() {
        createProfile(goal: .interviews)
        store.status = .inactive(expired: true)
        #expect(model.title == "Ana, sua base está guardada.")
        #expect(model.subtitle == "Assine de novo para continuar de onde parou.")

        appState.progress.completedLessonIds = ["a"]
        #expect(model.subtitle == "1 lição concluída à sua espera.")

        appState.progress.completedLessonIds = ["a", "b"]
        appState.progress.streakDays = 3
        #expect(model.subtitle == "2 lições concluídas e 3 dias de sequência esperam por você.")
    }

    @Test("The button and the terms repeat the price and the period")
    func prices() async throws {
        await model.appeared()
        #expect(model.buttonTitle.replacing("\u{A0}", with: " ") == "Assinar por R$ 99,90/ano")
        model.selected = .monthly
        #expect(model.buttonTitle.replacing("\u{A0}", with: " ") == "Assinar por R$ 19,90/mês")
        #expect(try #require(model.terms).replacing("\u{A0}", with: " ").contains("Renova por R$ 19,90 a cada mês"))
    }

    @Test("Until the store answers, nobody knows whether there is a subscription")
    func unknownStatus() {
        store.status = nil
        #expect(appState.isSubscribed == nil)
        appState.requiresSubscription = false
        #expect(appState.isSubscribed == true)
    }

    @Test("Without the store's key nothing is sold and nothing opens")
    func unavailableStore() async {
        let store = UnavailableSubscriptionStore()
        #expect(store.status?.isActive == false)
        #expect(await store.loadPlans() == nil)
        #expect(await store.purchase(.annual) == .failed)
        #expect(await store.restore() == .failed)
    }
}

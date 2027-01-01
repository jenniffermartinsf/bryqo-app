import Foundation
import Testing
@testable import BryqoDomain

@Suite("Subscription plans")
struct SubscriptionTests {
    private func plans(annual: String, monthly: String) -> SubscriptionPlans {
        SubscriptionPlans(
            annual: SubscriptionPlan(period: .annual, price: Price(amount: Decimal(string: annual)!, currency: "BRL")),
            monthly: SubscriptionPlan(period: .monthly, price: Price(amount: Decimal(string: monthly)!, currency: "BRL"))
        )
    }

    @Test("The annual plan shows the real saving and monthly cost")
    func saving() {
        let plans = plans(annual: "99.90", monthly: "19.90")
        #expect(plans.annualSavingsPercent == 58)
        #expect(plans.annual.monthlyPrice.amount == Decimal(string: "8.33"))
    }

    @Test("No saving is announced when there is none")
    func noSaving() {
        #expect(plans(annual: "240.00", monthly: "19.90").annualSavingsPercent == nil)
        #expect(plans(annual: "99.90", monthly: "0").annualSavingsPercent == nil)
    }

    @Test("Only what was bought at a store can be managed or refunded")
    func purchases() {
        #expect(SubscriptionStatus.active(period: .annual, until: nil, willRenew: true).isPurchase)
        #expect(!SubscriptionStatus.active(period: nil, until: nil, willRenew: false).isPurchase)
        #expect(!SubscriptionStatus.pending.isPurchase)
    }
}

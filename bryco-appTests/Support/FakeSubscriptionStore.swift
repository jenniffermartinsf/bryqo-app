import BryqoDomain
import Foundation
import Observation
@testable import bryco_app

/// A store that answers what the test wants.
@Observable
final class FakeSubscriptionStore: SubscriptionStore {
    var status: SubscriptionStatus?
    var plans: SubscriptionPlans? = SubscriptionPlans(
        annual: SubscriptionPlan(period: .annual, price: Price(amount: Decimal(string: "99.90")!, currency: "BRL")),
        monthly: SubscriptionPlan(period: .monthly, price: Price(amount: Decimal(string: "19.90")!, currency: "BRL"))
    )
    var purchaseResult = PurchaseResult.purchased
    var restoreResult = RestoreResult.nothingToRestore
    private(set) var calls: [String] = []

    init(_ status: SubscriptionStatus? = .inactive(expired: false)) { self.status = status }

    func refresh() async {}

    func loadPlans() async -> SubscriptionPlans? {
        calls.append("plans")
        return plans
    }

    func purchase(_ period: PlanPeriod) async -> PurchaseResult {
        calls.append("purchase:\(period)")
        if purchaseResult == .purchased { status = .active(period: period, until: nil, willRenew: true) }
        if purchaseResult == .pending { status = .pending }
        return purchaseResult
    }

    func restore() async -> RestoreResult {
        calls.append("restore")
        if restoreResult == .restored { status = .active(period: .annual, until: nil, willRenew: true) }
        return restoreResult
    }
}

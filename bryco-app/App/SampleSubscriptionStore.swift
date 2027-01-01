#if DEBUG
import BryqoDomain
import Foundation
import Observation

/// The made-up store of the UI tests: every purchase is approved, and nothing is kept.
@Observable
final class SampleSubscriptionStore: SubscriptionStore {
    private(set) var status: SubscriptionStatus?

    /// - Parameter situation: "inactive", "expired" or "pending"; anything else is an annual plan.
    init(situation: String?) {
        status = switch situation {
        case "inactive": .inactive(expired: false)
        case "expired": .inactive(expired: true)
        case "pending": .pending
        default: Self.active(.annual)
        }
    }

    func refresh() async {}

    func loadPlans() async -> SubscriptionPlans? {
        SubscriptionPlans(
            annual: SubscriptionPlan(period: .annual, price: Price(amount: Decimal(string: "99.90")!, currency: "BRL")),
            monthly: SubscriptionPlan(period: .monthly, price: Price(amount: Decimal(string: "19.90")!, currency: "BRL"))
        )
    }

    func purchase(_ period: PlanPeriod) async -> PurchaseResult {
        try? await Task.sleep(for: .seconds(1))
        status = Self.active(period)
        return .purchased
    }

    func restore() async -> RestoreResult { .nothingToRestore }

    private static func active(_ period: PlanPeriod) -> SubscriptionStatus {
        let end = Calendar.current.date(byAdding: .month, value: period.months, to: .now)!
        return .active(period: period, until: CalendarDay(end, in: .current), willRenew: true)
    }
}
#endif

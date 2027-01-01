import BryqoDomain
import Foundation

/// The Bryqo subscription. The screens don't know which store is behind it.
protocol SubscriptionStore: AnyObject {
    /// `nil` until the store answers for the first time. Offline, the last known one stands.
    var status: SubscriptionStatus? { get }
    /// Asks the store again: a subscription can end or start while the app is in the background.
    func refresh() async
    /// The plans with the store's prices, or `nil` when it didn't answer.
    func loadPlans() async -> SubscriptionPlans?
    /// Opens the store's purchase sheet. What opens the app is the `status`, not the answer.
    func purchase(_ period: PlanPeriod) async -> PurchaseResult
    func restore() async -> RestoreResult
}

nonisolated enum PurchaseResult: Sendable { case purchased, pending, cancelled, failed }

nonisolated enum RestoreResult: Sendable { case restored, nothingToRestore, failed }

/// Sells nothing and opens nothing: the App Store version until it has the key of the real billing.
/// The simulated store must never reach the people who use the app.
final class UnavailableSubscriptionStore: SubscriptionStore {
    let status: SubscriptionStatus? = .inactive(expired: false)

    func refresh() async {}
    func loadPlans() async -> SubscriptionPlans? { nil }
    func purchase(_ period: PlanPeriod) async -> PurchaseResult { .failed }
    func restore() async -> RestoreResult { .failed }
}

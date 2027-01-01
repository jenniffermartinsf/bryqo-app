#if DEBUG
import BryqoDomain
import Foundation
import Observation
import StoreKit
import UIKit

/// The development store: the products of `StoreKit/Bryqo.storekit`, sold by Xcode. The sheet is
/// Apple's, but no money is charged. In Xcode, Debug > StoreKit > Manage Transactions cancels,
/// expires, refunds and approves purchases.
@Observable
final class StoreKitSubscriptionStore: SubscriptionStore {
    private(set) var status: BryqoDomain.SubscriptionStatus?

    @ObservationIgnored private let defaults: UserDefaults
    @ObservationIgnored private var updates: [Task<Void, Never>] = []

    private static let groupID = "21500001"
    private static let pendingKey = "bryqo.subscription.pendingSince"
    /// A payment that takes longer than this was refused, and the person can try again.
    private static let pendingLimit: TimeInterval = 3 * 24 * 60 * 60

    init(defaults: UserDefaults = .standard) {
        self.defaults = defaults
        updates = [
            Task { [weak self] in
                await self?.refresh()
                // Approved later, renewed or bought on another device.
                for await update in Transaction.updates {
                    if case .verified(let transaction) = update { await transaction.finish() }
                    await self?.refresh()
                }
            },
            Task { [weak self] in
                for await _ in Product.SubscriptionInfo.Status.updates { await self?.refresh() }
            },
        ]
    }

    isolated deinit { updates.forEach { $0.cancel() } }

    func refresh() async {
        guard let states = try? await Product.SubscriptionInfo.status(for: Self.groupID) else {
            if status == nil { status = .inactive(expired: false) }
            return
        }
        let current = Self.status(from: states)
        if current.isActive { defaults.removeObject(forKey: Self.pendingKey) }
        status = !current.isActive && isPending ? .pending : current
    }

    func loadPlans() async -> SubscriptionPlans? {
        guard let products = try? await Product.products(for: PlanPeriod.allCases.map(\.productID)),
              let annual = products.plan(.annual), let monthly = products.plan(.monthly) else { return nil }
        return SubscriptionPlans(annual: annual, monthly: monthly)
    }

    func purchase(_ period: PlanPeriod) async -> PurchaseResult {
        let scenes = UIApplication.shared.connectedScenes
        guard let scene = scenes.first(where: { $0.activationState == .foregroundActive }) ?? scenes.first,
              let product = try? await Product.products(for: [period.productID]).first,
              let result = try? await product.purchase(confirmIn: scene) else { return .failed }
        switch result {
        case .success(.verified(let transaction)):
            await transaction.finish()
            await refresh()
            return .purchased
        case .pending:
            defaults.set(Date.now, forKey: Self.pendingKey)
            await refresh()
            return .pending
        case .userCancelled:
            return .cancelled
        case .success(.unverified):
            return .failed
        @unknown default:
            return .failed
        }
    }

    /// Also ends the wait for a payment that was refused, so the person can try again.
    func restore() async -> RestoreResult {
        do {
            try await AppStore.sync()
        } catch {
            return .failed
        }
        defaults.removeObject(forKey: Self.pendingKey)
        await refresh()
        return status?.isActive == true ? .restored : .nothingToRestore
    }

    private var isPending: Bool {
        guard let since = defaults.object(forKey: Self.pendingKey) as? Date else { return false }
        return Date.now.timeIntervalSince(since) < Self.pendingLimit
    }

    private static func status(from states: [Product.SubscriptionInfo.Status]) -> BryqoDomain.SubscriptionStatus {
        let active = states.first { $0.state == .subscribed || $0.state == .inGracePeriod }
        guard let active, case .verified(let transaction) = active.transaction else {
            return .inactive(expired: !states.isEmpty)
        }
        var willRenew = false
        if case .verified(let renewal) = active.renewalInfo { willRenew = renewal.willAutoRenew }
        return .active(
            period: PlanPeriod.allCases.first { $0.productID == transaction.productID },
            until: transaction.expirationDate.map { CalendarDay($0, in: .current) },
            willRenew: willRenew
        )
    }
}

private extension PlanPeriod {
    var productID: String {
        switch self {
        case .annual: "bryqo_anual"
        case .monthly: "bryqo_mensal"
        }
    }
}

private extension [Product] {
    func plan(_ period: PlanPeriod) -> SubscriptionPlan? {
        first { $0.id == period.productID }.map {
            SubscriptionPlan(period: period, price: Price(amount: $0.price, currency: $0.priceFormatStyle.currencyCode))
        }
    }
}
#endif

import Foundation

public enum SubscriptionStatus: Equatable, Sendable {
    /// Never subscribed or, when `expired`, subscribed and the period ended.
    case inactive(expired: Bool)
    /// The store is still confirming the payment: the app stays closed.
    case pending
    /// `until` is the next renewal or, without `willRenew`, the last day of access; `nil` when the
    /// store doesn't say. Without a `period`, access was granted with no purchase.
    case active(period: PlanPeriod?, until: CalendarDay?, willRenew: Bool)

    public var isActive: Bool {
        if case .active = self { true } else { false }
    }

    /// Active and bought at a store, not granted by hand: there is something to manage or refund.
    public var isPurchase: Bool {
        if case .active(_?, _, _) = self { true } else { false }
    }
}

public enum PlanPeriod: CaseIterable, Sendable {
    case annual, monthly

    public var months: Int {
        switch self {
        case .annual: 12
        case .monthly: 1
        }
    }
}

/// An amount in the store's currency. `currency` is the ISO 4217 code, like "BRL".
public struct Price: Equatable, Sendable {
    public let amount: Decimal
    public let currency: String

    public init(amount: Decimal, currency: String) {
        self.amount = amount
        self.currency = currency
    }
}

public struct SubscriptionPlan: Equatable, Sendable {
    public let period: PlanPeriod
    public let price: Price

    public init(period: PlanPeriod, price: Price) {
        self.period = period
        self.price = price
    }

    /// The cost per month, rounded to the cent. Supporting information: the charge is `price`.
    public var monthlyPrice: Price {
        Price(amount: (price.amount / Decimal(period.months)).rounded(scale: 2, .plain), currency: price.currency)
    }
}

public struct SubscriptionPlans: Equatable, Sendable {
    public let annual: SubscriptionPlan
    public let monthly: SubscriptionPlan

    public init(annual: SubscriptionPlan, monthly: SubscriptionPlan) {
        self.annual = annual
        self.monthly = monthly
    }

    public subscript(period: PlanPeriod) -> SubscriptionPlan {
        switch period {
        case .annual: annual
        case .monthly: monthly
        }
    }

    /// What the annual plan saves over twelve months of the monthly one, rounded down: it never
    /// promises more than the math gives. `nil` when there is no advantage.
    public var annualSavingsPercent: Int? {
        let yearOfMonthly = monthly.price.amount * Decimal(PlanPeriod.annual.months)
        guard yearOfMonthly > 0, annual.price.amount < yearOfMonthly else { return nil }
        let percent = (yearOfMonthly - annual.price.amount) * 100 / yearOfMonthly
        let whole = NSDecimalNumber(decimal: percent.rounded(scale: 0, .down)).intValue
        return whole > 0 ? whole : nil
    }
}

private extension Decimal {
    func rounded(scale: Int, _ mode: NSDecimalNumber.RoundingMode) -> Decimal {
        var value = self
        var result = Decimal()
        NSDecimalRound(&result, &value, scale, mode)
        return result
    }
}

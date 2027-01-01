import BryqoDomain
import Foundation
import Observation

/// Three are enough to decide. The first one answers what held the person back.
enum PaywallBenefit: CaseIterable {
    case challenges, dailyTraining, fundamentals, reviews

    static func order(for obstacle: LearningObstacle?) -> [PaywallBenefit] {
        let first: PaywallBenefit = switch obstacle {
        case .keepsStopping: .dailyTraining
        case .forgets: .reviews
        case .notStarted: .fundamentals
        case .cantDoAlone, nil: .challenges
        }
        return Array(([first] + allCases.filter { $0 != first }).prefix(3))
    }
}

/// The price screen's data and behaviour. `PaywallView` only draws it and forwards taps.
@Observable
final class PaywallModel {
    enum Plans: Equatable {
        case loading, unavailable
        case ready(SubscriptionPlans)
    }

    enum Message: Equatable {
        case restored, purchaseFailed, nothingToRestore, restoreFailed

        var text: String {
            switch self {
            case .restored: "Compra restaurada. Abrindo o seu vale."
            case .purchaseFailed: "A compra não foi concluída. Tente de novo."
            case .nothingToRestore: "Não encontramos uma assinatura nesta conta da App Store."
            case .restoreFailed: "Não deu para consultar a App Store. Confira a internet e tente de novo."
            }
        }
    }

    private(set) var plans = Plans.loading
    var selected = PlanPeriod.annual
    private(set) var isBusy = false
    private(set) var message: Message?
    /// Counts failures, so the haptic also plays when the same one repeats.
    private(set) var failureCount = 0

    private let appState: BryqoAppState
    /// How long the success stays on screen before the app opens.
    @ObservationIgnored private let celebration: Duration
    @ObservationIgnored private var hasCountedView = false

    init(appState: BryqoAppState, celebration: Duration = .seconds(1.2)) {
        self.appState = appState
        self.celebration = celebration
    }

    // MARK: - Store

    private var status: SubscriptionStatus? { appState.subscriptionStore.status }
    var isActive: Bool { status?.isActive == true }
    var isPending: Bool { status == .pending }
    var isExpired: Bool { status == .inactive(expired: true) }
    var canChoosePlan: Bool { !isBusy && !isPending && !isActive }

    var canSubscribe: Bool {
        if case .ready = plans { canChoosePlan } else { false }
    }

    func appeared() async {
        if !hasCountedView {
            hasCountedView = true
            BryqoAnalytics.paywallViewed()
        }
        if case .ready = plans { return }
        await loadPlans()
    }

    func loadPlans() async {
        plans = .loading
        plans = await appState.subscriptionStore.loadPlans().map(Plans.ready) ?? .unavailable
    }

    func subscribe() async {
        guard canSubscribe else { return }
        await talkToStore {
            switch await appState.subscriptionStore.purchase(selected) {
            case .failed: .purchaseFailed
            // Bought or pending, the status tells the story; giving up is not an error.
            case .purchased, .pending, .cancelled: nil
            }
        }
    }

    func restore() async {
        await talkToStore {
            switch await appState.subscriptionStore.restore() {
            case .restored: .restored
            case .nothingToRestore: .nothingToRestore
            case .failed: .restoreFailed
            }
        }
    }

    /// One conversation at a time: tapping twice doesn't open two purchases.
    private func talkToStore(_ action: () async -> Message?) async {
        guard !isBusy else { return }
        isBusy = true
        message = nil
        // The status changes before the person has seen that it worked.
        appState.holdsPaywall = true
        defer { appState.holdsPaywall = false }
        message = await action()
        isBusy = false
        if let message, message != .restored { failureCount += 1 }
        if isActive { try? await Task.sleep(for: celebration) }
    }

    // MARK: - Texts

    var benefits: [String] {
        PaywallBenefit.order(for: appState.learningObstacle).map { benefit in
            switch benefit {
            case .challenges: "Desafios com código que você monta e executa"
            case .dailyTraining: "Treino novo todo dia, em poucos minutos"
            case .fundamentals:
                "\(Set(appState.content.units.map(\.track.id)).count) trilhas com \(appState.content.units.flatMap(\.lessons).count) lições, do zero"
            case .reviews: "Revisão pouco antes de você esquecer"
            }
        }
    }

    var title: String {
        let name = appState.profile?.displayName ?? ""
        let text = if isExpired {
            "sua base está guardada."
        } else {
            switch appState.profile.flatMap({ LearningGoal(rawValue: $0.goal) }) {
            case .interviews: "chegue à entrevista com a base firme."
            case .fillGaps: "vamos fechar essas lacunas."
            case .reviewFundamentals: "traga os fundamentos de volta."
            case .solidFoundation, nil: "sua base começa hoje."
            }
        }
        return name.isEmpty ? text.prefix(1).uppercased() + text.dropFirst() : "\(name), \(text)"
    }

    /// For someone coming back, what they already built, in their own numbers.
    var subtitle: String {
        guard isExpired else { return "Treine lógica na palma da mão." }
        let lessonCount = appState.completedLessonCount
        guard lessonCount > 0 else { return "Assine de novo para continuar de onde parou." }
        let lessons = lessonCount == 1 ? "1 lição concluída" : "\(lessonCount) lições concluídas"
        let days = appState.progress.streakDays
        guard days > 0 else { return "\(lessons) à sua espera." }
        return "\(lessons) e \(days) \(days == 1 ? "dia" : "dias") de sequência esperam por você."
    }

    /// The price, how often it is charged and how to stop: all of it before the purchase.
    var terms: String? {
        guard case .ready(let plans) = plans else { return nil }
        let every = selected == .annual ? "cada ano" : "cada mês"
        return "O Bryqo funciona por assinatura. Renova por \(plans[selected].price.formatted) a \(every) até você cancelar. Cancele quando quiser na App Store."
    }

    /// The button repeats the price and the period: nobody subscribes without knowing how much.
    var buttonTitle: String {
        if isActive { return "Assinatura ativa!" }
        if isBusy { return "Falando com a App Store…" }
        guard case .ready(let plans) = plans else { return "Assinar" }
        return "Assinar por \(plans[selected].price.formatted)/\(selected == .annual ? "ano" : "mês")"
    }

    var buttonState: BryqoButtonState {
        if isActive { return .success }
        if isBusy { return .loading }
        if isPending { return .disabled(missing: "Aguardando o pagamento") }
        return switch plans {
        case .loading: .disabled(missing: "Carregando os planos")
        case .unavailable: .disabled(missing: "Planos indisponíveis agora")
        case .ready: message == .purchaseFailed ? .error : .normal
        }
    }
}

extension Price {
    /// "R$ 99,90": the store's currency, written the Brazilian way.
    var formatted: String {
        amount.formatted(.currency(code: currency).locale(Locale(identifier: "pt_BR")))
    }
}

import BryqoDomain
import SwiftUI

/// The last stop before the app: what the subscription gives, how much it costs and how to stop it.
struct PaywallView: View {
    let appState: BryqoAppState

    @State private var model: PaywallModel
    @State private var showsAccount = false

    init(appState: BryqoAppState) {
        self.appState = appState
        _model = State(initialValue: PaywallModel(appState: appState))
    }

    var body: some View {
        NavigationStack {
            SceneBeside {
                DawnValley()
            } page: { isBeside in
                page(isBeside: isBeside)
            }
            .background(BryqoTheme.background)
            .toolbarVisibility(.hidden, for: .navigationBar)
            .navigationDestination(isPresented: $showsAccount) {
                ProfileView(appState: appState, isOutsideTabs: true)
                    .navigationTitle("Minha conta")
                    .toolbarTitleDisplayMode(.inline)
            }
        }
        .task { await model.appeared() }
        .sensoryFeedback(.success, trigger: model.isActive) { _, isActive in isActive }
        .sensoryFeedback(.error, trigger: model.failureCount)
        .sensoryFeedback(.selection, trigger: model.selected)
        .onChange(of: model.isActive) { _, isActive in
            if isActive { announce("Assinatura ativa!") }
        }
    }

    private func page(isBeside: Bool) -> some View {
        GeometryReader { proxy in
            let topInset = proxy.safeAreaInsets.top
            let sceneHeight = isBeside ? 0 : ValleyPanorama.height(in: proxy.size, perWidth: 0.54)
            ScrollView {
                VStack(spacing: 0) {
                    if !isBeside { DawnValley().frame(height: sceneHeight) }
                    offer
                        .padding(.horizontal, BryqoTheme.Spacing.xl)
                        // Over the end of the scene, already dark: the links fit the first screen.
                        .padding(.top, isBeside ? topInset + BryqoTheme.Spacing.xl : -BryqoTheme.Spacing.xl)
                        .bryqoReadableWidth()
                }
            }
            .ignoresSafeArea(edges: .top)
            .modifier(StatusBarCover(height: topInset, sceneHeight: sceneHeight))
        }
        // Only the button stays put: the price and the terms are never hidden behind it.
        .safeAreaInset(edge: .bottom, spacing: 0) { subscribeButton }
    }

    private var offer: some View {
        VStack(alignment: .leading, spacing: BryqoTheme.Spacing.lg) {
            VStack(alignment: .leading, spacing: BryqoTheme.Spacing.sm) {
                BryqoTopicTitle(title: model.title, size: 30)
                Text(model.subtitle)
                    .foregroundStyle(OnboardingPalette.body)
                    .fixedSize(horizontal: false, vertical: true)
            }

            VStack(alignment: .leading, spacing: BryqoTheme.Spacing.md) {
                ForEach(model.benefits, id: \.self) { benefit in
                    Label {
                        Text(benefit).foregroundStyle(BryqoTheme.textPrimary)
                    } icon: {
                        Image(systemName: "checkmark").foregroundStyle(BryqoTheme.primary)
                    }
                    .font(.body.weight(.medium))
                    .fixedSize(horizontal: false, vertical: true)
                }
                // No reviews yet, so the screen tells the truth. Real ones can replace it, never made-up ones.
                if !model.isExpired {
                    Text("O Bryqo está começando agora. Assine e faça parte da primeira turma.")
                        .font(.subheadline)
                        .foregroundStyle(BryqoTheme.sun)
                        .fixedSize(horizontal: false, vertical: true)
                }
            }

            plans
            // Their touch area already leaves the space above.
            links.padding(.top, -BryqoTheme.Spacing.lg)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
    }

    // MARK: - Plans

    private var plans: some View {
        VStack(spacing: BryqoTheme.Spacing.md) {
            switch model.plans {
            case .loading:
                // The place of the plans, so that the screen doesn't jump when the prices arrive.
                ForEach([96.0, 76.0], id: \.self) { height in
                    RoundedRectangle(cornerRadius: BryqoTheme.Radius.input)
                        .fill(BryqoTheme.option)
                        .frame(height: height)
                }
                .accessibilityHidden(true)
            case .unavailable:
                VStack(spacing: BryqoTheme.Spacing.sm) {
                    Text("Não conseguimos carregar os planos.")
                        .font(.headline)
                        .foregroundStyle(BryqoTheme.textPrimary)
                        .fixedSize(horizontal: false, vertical: true)
                    BryqoTextButton(title: "Tentar de novo", tint: BryqoTheme.primary) {
                        Task { await model.loadPlans() }
                    }
                }
                .frame(maxWidth: .infinity)
                .onAppear { announce("Não conseguimos carregar os planos.") }
            case .ready(let plans):
                ForEach(PlanPeriod.allCases, id: \.self) { period in
                    PlanOption(
                        plan: plans[period],
                        savingsPercent: period == .annual ? plans.annualSavingsPercent : nil,
                        isSelected: period == model.selected
                    ) {
                        model.selected = period
                    }
                    .disabled(!model.canChoosePlan)
                }
            }
            if let note {
                Text(note.text)
                    .font(.subheadline.weight(.semibold))
                    .foregroundStyle(note.tint)
                    .fixedSize(horizontal: false, vertical: true)
                    .frame(maxWidth: .infinity, alignment: .leading)
                    .onChange(of: note.text, initial: true) { _, text in announce(text) }
            }
            if let terms = model.terms {
                Text(terms)
                    .font(.footnote)
                    .foregroundStyle(OnboardingPalette.body)
                    .fixedSize(horizontal: false, vertical: true)
                    .frame(maxWidth: .infinity, alignment: .leading)
            }
        }
    }

    /// A payment on its way, or how the last action ended.
    private var note: (text: String, tint: Color)? {
        if model.isPending {
            return ("Seu pagamento está sendo confirmado. Liberamos o app assim que a Apple avisar.", BryqoTheme.sun)
        }
        return model.message.map { ($0.text, $0 == .restored ? BryqoTheme.success : BryqoTheme.warning) }
    }

    // MARK: - Links and button

    private var links: some View {
        WrapLayout(spacing: BryqoTheme.Spacing.lg) {
            Button { Task { await model.restore() } } label: { link("Restaurar compra") }
                .disabled(model.isBusy)
            Link(destination: URL(string: "https://bryqo.com.br/privacidade/")!) { link("Privacidade") }
            Link(destination: URL(string: "https://bryqo.com.br/termos/")!) { link("Termos") }
            Button { showsAccount = true } label: { link("Minha conta") }
                .disabled(model.isBusy)
        }
        .buttonStyle(PressScaleButtonStyle())
    }

    private func link(_ title: String) -> some View {
        Text(title)
            .font(.footnote.weight(.semibold))
            .foregroundStyle(Color(hex: 0x7FB6E1))
            .frame(minWidth: 44, minHeight: 44)
            .contentShape(.rect)
    }

    private var subscribeButton: some View {
        BryqoPrimaryButton(title: model.buttonTitle, state: model.buttonState) {
            Task { await model.subscribe() }
        }
        .padding(.horizontal, BryqoTheme.Spacing.xl)
        .padding(.vertical, BryqoTheme.Spacing.md)
        .bryqoReadableWidth()
        .background(BryqoTheme.background)
    }

    private func announce(_ message: String) {
        AccessibilityNotification.Announcement(message).post()
    }
}

/// The amount charged is the biggest text; the cost per month only supports it.
private struct PlanOption: View {
    let plan: SubscriptionPlan
    let savingsPercent: Int?
    let isSelected: Bool
    let action: () -> Void

    var body: some View {
        let state: BryqoOptionState = isSelected ? .selected : .idle
        Button(action: action) {
            HStack(spacing: BryqoTheme.Spacing.md) {
                Image(systemName: state.icon)
                    .font(.title3)
                    .foregroundStyle(state.tint)
                    .contentTransition(.symbolEffect(.replace))
                VStack(alignment: .leading, spacing: 2) {
                    BryqoAdaptiveStack(spacing: BryqoTheme.Spacing.sm) {
                        Text(plan.period == .annual ? "Anual" : "Mensal")
                            .font(.headline)
                            .foregroundStyle(OnboardingPalette.body)
                        if let savingsPercent {
                            Text("Economize \(savingsPercent)%")
                                .font(.footnote.bold())
                                .foregroundStyle(BryqoTheme.onPrimary)
                                .padding(.horizontal, 10)
                                .padding(.vertical, 3)
                                .background(BryqoTheme.primary, in: .capsule)
                        }
                    }
                    Text("\(plan.price.formatted) por \(plan.period == .annual ? "ano" : "mês")")
                        .font(.title3.bold())
                        .foregroundStyle(BryqoTheme.textPrimary)
                    if plan.period == .annual {
                        Text("equivale a \(plan.monthlyPrice.formatted) por mês")
                            .font(.subheadline)
                            .foregroundStyle(OnboardingPalette.body)
                    }
                }
                .multilineTextAlignment(.leading)
                .fixedSize(horizontal: false, vertical: true)
                .frame(maxWidth: .infinity, alignment: .leading)
            }
            .padding(.horizontal, 14)
            .padding(.vertical, BryqoTheme.Spacing.md)
            .bryqoOptionBox(state)
        }
        .buttonStyle(PressScaleButtonStyle())
        .accessibilityElement(children: .combine)
        .accessibilityAddTraits(isSelected ? [.isButton, .isSelected] : .isButton)
    }
}

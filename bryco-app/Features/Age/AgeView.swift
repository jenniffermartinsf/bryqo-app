import BryqoDomain
import SwiftUI

/// The first question of the app. It never says the minimum age, so nobody is led to make up a date.
struct AgeView: View {
    private let isBlocked: Bool
    @State private var model: AgeModel

    init(appState: BryqoAppState) {
        isBlocked = appState.ageCheck == .underage
        _model = State(initialValue: AgeModel(today: { appState.today }, onAnswer: { appState.ageCheck = $0 }))
    }

    var body: some View {
        ZStack {
            BryqoTheme.background.ignoresSafeArea()
            if isBlocked {
                UnderageView().transition(.opacity)
            } else {
                BirthDateStep(model: model).transition(.opacity)
            }
        }
        .animation(.easeOut(duration: 0.3), value: isBlocked)
        .onChange(of: isBlocked) { AccessibilityNotification.ScreenChanged().post() }
    }
}

private struct BirthDateStep: View {
    @Bindable var model: AgeModel

    @FocusState private var isFocused: Bool
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    var body: some View {
        VStack(spacing: 0) {
            OnboardingStepBody {
                BrixAvatar(mood: .happy, size: 88)
                    .padding(.bottom, BryqoTheme.Spacing.lg)
                OnboardingTitle(text: "Quando você nasceu?")
                OnboardingDescription(text: "Serve só para conferir a sua idade. A data não é guardada nem enviada.")

                field
                    .padding(.top, 24)
                    .phaseAnimator([0.0, -8, 8, -4, 0], trigger: model.failureCount) { view, offset in
                        view.offset(x: reduceMotion ? 0 : offset)
                    } animation: { _ in
                        .easeInOut(duration: 0.07)
                    }

                if model.isInvalid {
                    EntryErrorLabel(message: "Essa data não parece certa. Confira o dia, o mês e o ano.")
                        .padding(.top, BryqoTheme.Spacing.md)
                }
            }
            .frame(maxHeight: .infinity)

            BryqoPrimaryButton(
                title: "Continuar",
                state: model.isComplete ? .normal : .disabled(missing: "Digite a data completa"),
                action: submit
            )
            .padding(.horizontal, BryqoTheme.Spacing.xl)
            .bryqoReadableWidth()
            .padding(.top, BryqoTheme.Spacing.sm)
            .padding(.bottom, BryqoTheme.Spacing.xl)
        }
        .sensoryFeedback(.error, trigger: model.failureCount)
        .alert("Confira a data", isPresented: isConfirming, presenting: model.confirming) { _ in
            Button("Corrigir", role: .cancel) { model.fixDate() }
            Button("Sim, está certa") { model.confirmDate() }
        } message: { date in
            Text("Você nasceu em \(date.fullText)?")
        }
    }

    private var field: some View {
        VStack(spacing: BryqoTheme.Spacing.sm) {
            // The mask is the placeholder; one of the field's own would show through it.
            TextField("", text: $model.digits)
                .accessibilityLabel("Data de nascimento: dia, mês e ano")
                .foregroundStyle(.clear)
                .tint(.clear)
                .keyboardType(.numberPad)
                .autocorrectionDisabled()
                .focused($isFocused)
                .accessibilityValue(model.typedDate)
                .frame(minHeight: 44)
                .overlay(alignment: .leading) {
                    Text("\(Text(model.typedDate).foregroundStyle(BryqoTheme.textPrimary))\(Text(model.missingDate).foregroundStyle(BryqoTheme.textSecondary))")
                        .fixedSize()
                        .accessibilityHidden(true)
                        .allowsHitTesting(false)
                }
                .font(.title.monospaced().bold())
                // The whole date has to fit the line.
                .dynamicTypeSize(...DynamicTypeSize.accessibility2)
            Capsule()
                .fill(lineColor)
                .frame(height: 2)
        }
        .contentShape(.rect)
        .onTapGesture { isFocused = true }
        .animation(.easeOut(duration: 0.18), value: isFocused)
    }

    private var lineColor: Color {
        if model.isInvalid { BryqoTheme.error } else if isFocused { BryqoTheme.primary } else { BryqoTheme.stone }
    }

    /// The alert's buttons change the model; closing it any other way counts as fixing the date.
    private var isConfirming: Binding<Bool> {
        Binding { model.confirming != nil } set: { if !$0 { model.fixDate() } }
    }

    private func submit() {
        isFocused = false
        model.submit()
    }
}

private struct UnderageView: View {
    var body: some View {
        OnboardingStepBody(alignment: .center) {
            BrixAvatar(mood: .neutral, size: 144)
                .padding(.bottom, BryqoTheme.Spacing.xl)
            OnboardingTitle(text: "O Bryqo é para maiores de \(AgeRules.minimumAge) anos.")
            OnboardingDescription(
                text: "Por isso, não dá para continuar agora. Sua data de nascimento não foi guardada."
            )
        }
        .multilineTextAlignment(.center)
    }
}

#Preview {
    AgeView(appState: BryqoAppState(inMemory: true))
}

import StoreKit
import SwiftUI

struct DeleteAccountView: View {
    @Bindable var model: DeleteAccountModel

    @Environment(\.dismiss) private var dismiss
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @State private var isManagingSubscription = false
    @FocusState private var isPasswordFocused: Bool

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: BryqoTheme.Spacing.xl) {
                BrixAvatar(mood: .neutral, size: 88)
                BryqoTopicTitle(title: "Excluir sua conta?")
                Text("Sua conta, seu progresso, suas revisões e sua foto serão apagados para sempre, neste aparelho e na nuvem. Não dá para desfazer.")
                    .foregroundStyle(BryqoTheme.textSecondary)
                    .fixedSize(horizontal: false, vertical: true)

                if model.isSubscribed { subscriptionWarning }

                switch model.step {
                case .identity: identity.transition(.opacity)
                case .final: final.transition(.opacity)
                }

                if let message = model.errorMessage { EntryErrorLabel(message: message) }

                actions
            }
            .padding(BryqoTheme.Spacing.xl)
            .bryqoReadableWidth()
        }
        .scrollBounceBehavior(.basedOnSize)
        .scrollDismissesKeyboard(.interactively)
        .background(BryqoTheme.background.ignoresSafeArea())
        .animation(.easeOut(duration: 0.2), value: model.step)
        .animation(.easeOut(duration: 0.2), value: model.errorMessage)
        .interactiveDismissDisabled(model.work != nil)
        .sensoryFeedback(.error, trigger: model.failureCount)
        .onChange(of: model.step) { AccessibilityNotification.ScreenChanged().post() }
    }

    @ViewBuilder
    private var identity: some View {
        switch model.method {
        case .email, nil:
            EntryField(title: "Digite sua senha para confirmar", error: nil) {
                SecureField("Digite sua senha para confirmar", text: $model.password, prompt: Text(verbatim: ""))
                    // VoiceOver reads the prompt instead of the title, and this one is empty.
                    .accessibilityLabel("Digite sua senha para confirmar")
                    .textContentType(.password)
                    .submitLabel(.continue)
                    .focused($isPasswordFocused)
                    .onSubmit(confirm)
            }
            .phaseAnimator([0.0, -8, 8, -4, 0], trigger: model.failureCount) { view, offset in
                view.offset(x: reduceMotion ? 0 : offset)
            } animation: { _ in
                .easeInOut(duration: 0.07)
            }
            .disabled(model.work != nil)
        case .google:
            note("Para confirmar, você vai escolher de novo a sua conta Google.")
        case .apple:
            note("Para confirmar, você vai entrar de novo com a sua conta Apple.")
        }
    }

    private var subscriptionWarning: some View {
        VStack(alignment: .leading, spacing: 0) {
            Text("Excluir a conta não cancela a assinatura. Cancele antes na App Store para não receber uma nova cobrança.")
                .font(.headline)
                .foregroundStyle(BryqoTheme.sun)
                .fixedSize(horizontal: false, vertical: true)
            Button { isManagingSubscription = true } label: {
                Text("Gerenciar na App Store")
                    .font(.headline)
                    .foregroundStyle(BryqoTheme.primary)
                    .frame(minHeight: 44)
                    .contentShape(.rect)
            }
            .buttonStyle(PressScaleButtonStyle())
            .disabled(model.work != nil)
            .manageSubscriptionsSheet(isPresented: $isManagingSubscription)
        }
    }

    private var final: some View {
        note("Tudo certo. Se ainda quiser excluir, segure o botão até ele encher.")
    }

    private func note(_ text: String) -> some View {
        Text(text)
            .font(.headline)
            .foregroundStyle(BryqoTheme.textPrimary)
            .fixedSize(horizontal: false, vertical: true)
    }

    private var actions: some View {
        VStack(spacing: BryqoTheme.Spacing.md) {
            switch model.step {
            case .identity:
                BryqoPrimaryButton(title: confirmTitle, state: confirmState, action: confirm)
            case .final:
                HoldToConfirmButton(
                    title: "Segure para excluir para sempre",
                    workingTitle: "Excluindo…",
                    confirmation: "Excluir para sempre",
                    isWorking: model.work == .deleting,
                    action: deleteForever
                )
            }
            BryqoTextButton(title: "Manter minha conta") { dismiss() }
                .disabled(model.work != nil)
        }
    }

    private var confirmTitle: String {
        switch model.method {
        case .google: "Continuar com Google"
        case .apple: "Continuar com Apple"
        case .email, nil: "Continuar"
        }
    }

    private var confirmState: BryqoButtonState {
        if model.work != nil { return .loading }
        return model.missing.map { .disabled(missing: $0) } ?? .normal
    }

    private func confirm() {
        isPasswordFocused = false
        Task { await model.confirmIdentity() }
    }

    // Outlives the sheet on purpose: the login going away closes it, and the device still has to be erased.
    private func deleteForever() {
        Task { await model.deleteForever() }
    }
}

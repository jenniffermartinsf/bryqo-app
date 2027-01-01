import PhotosUI
import StoreKit
import SwiftUI

struct ProfileView: View {
    @State private var model: ProfileModel
    /// Opened from the paywall: there is nowhere to go back to after redoing the onboarding.
    private let isOutsideTabs: Bool

    // Presentation only: which picker or dialog is open.
    @Environment(\.dynamicTypeSize) private var dynamicTypeSize
    @State private var selectedPhotoItem: PhotosPickerItem?
    @State private var isPickingPhoto = false
    @State private var isConfirmingReviewReset = false
    @State private var isConfirmingSignOut = false
    @State private var isManagingSubscription = false
    @State private var isAskingForRefund = false
    @State private var isRenaming = false
    @State private var newName = ""
    @State private var isShowingPhotoOptions = false
    @State private var personalData: PersonalDataFile?
    @State private var isSavingPersonalData = false
    @Environment(\.openURL) private var openURL

    init(appState: BryqoAppState, isOutsideTabs: Bool = false) {
        self.isOutsideTabs = isOutsideTabs
        _model = State(initialValue: ProfileModel(appState: appState))
    }

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: BryqoTheme.Spacing.xl) {
                if !isOutsideTabs { BryqoScreenTitle(title: "Perfil") }
                identity
                BryqoDivider()
                BryqoMetricStrip(metrics: [
                    BryqoMetric(value: model.streakDays, label: model.streakDays == 1 ? "dia" : "dias", tint: BryqoTheme.coral),
                    BryqoMetric(value: model.xp, label: "XP", tint: BryqoTheme.sun),
                    BryqoMetric(
                        value: model.completedLessons, label: model.completedLessons == 1 ? "lição" : "lições",
                        tint: BryqoTheme.success
                    ),
                ])
                BryqoDivider()
                account
                BryqoDivider()
                if let subscription = model.subscription {
                    section(for: subscription)
                    BryqoDivider()
                }
                preferences
                BryqoDivider()
                privacy
            }
            .padding(BryqoTheme.Spacing.xl)
            .bryqoReadableWidth()
        }
        // The text must not run under the clock: the color also fills the status bar.
        .safeAreaInset(edge: .top, spacing: 0) { Color.clear.frame(height: 0).background(BryqoTheme.background) }
        .background(BryqoTheme.background)
        .task { await model.loadAvatar() }
        .task { await model.refreshAccount() }
        // Tied to the selection: picking another photo cancels the one still loading.
        .task(id: selectedPhotoItem) { await model.usePhoto(selectedPhotoItem) }
    }

    // MARK: - Identity

    private var identity: some View {
        VStack(alignment: .leading, spacing: BryqoTheme.Spacing.md) {
            BryqoAdaptiveStack(spacing: BryqoTheme.Spacing.lg) {
                avatar
                VStack(alignment: .leading, spacing: BryqoTheme.Spacing.xs) {
                    Text(model.displayName)
                        .font(.title.bold())
                        .foregroundStyle(BryqoTheme.textPrimary)
                    Text(model.subtitle)
                        .font(.subheadline)
                        .foregroundStyle(BryqoTheme.textSecondary)
                }
                .fixedSize(horizontal: false, vertical: true)
                .accessibilityElement(children: .combine)
            }
            if case .failed(let failure) = model.avatarUpdate {
                Label(failure.message, systemImage: "exclamationmark.triangle.fill")
                    .font(.footnote.weight(.semibold))
                    .foregroundStyle(BryqoTheme.error)
                    .transition(.opacity)
            }
        }
        .animation(.easeOut(duration: 0.2), value: model.avatarUpdate)
        .onChange(of: model.avatarUpdate) { _, update in
            // The message appears under the avatar; VoiceOver hears it without going looking.
            if case .failed(let failure) = update {
                AccessibilityNotification.Announcement(failure.message).post()
            }
        }
    }

    private var avatar: some View {
        // A Button + .photosPicker keeps the label on the main actor; PhotosPicker's own
        // label closure must be Sendable, which a view built from main-actor state isn't.
        Button {
            if model.avatarImage == nil { isPickingPhoto = true } else { isShowingPhotoOptions = true }
        } label: {
            avatarCircle
                .overlay {
                    if model.avatarUpdate == .loading {
                        // Opaque enough to hide the old picture: it's about to be replaced.
                        Circle()
                            .fill(.regularMaterial)
                            .overlay { ProgressView().controlSize(.large) }
                            .transition(.opacity)
                    }
                }
                .overlay(alignment: .bottomTrailing) {
                    Image(systemName: "camera.fill")
                        .bryqoFont(13, weight: .bold)
                        .foregroundStyle(BryqoTheme.onPrimary)
                        .frame(width: 30, height: 30)
                        .background(BryqoTheme.primary)
                        .clipShape(Circle())
                        .overlay { Circle().stroke(BryqoTheme.background, lineWidth: 2) }
                        .offset(x: 2, y: 2)
                }
        }
        .buttonStyle(.plain)
        .disabled(model.avatarUpdate == .loading)
        .confirmationDialog("Foto de perfil", isPresented: $isShowingPhotoOptions) {
            Button("Escolher outra foto") { isPickingPhoto = true }
            Button("Voltar para o Brix", action: removePhoto)
        }
        .photosPicker(isPresented: $isPickingPhoto, selection: $selectedPhotoItem, matching: .images)
        .accessibilityLabel("Alterar foto de perfil")
        .accessibilityValue(model.avatarUpdate == .loading ? "Carregando foto" : "")
    }

    @ViewBuilder
    private var avatarCircle: some View {
        if let uiImage = model.avatarImage {
            Image(uiImage: uiImage)
                .resizable()
                .scaledToFill()
                .frame(width: 96, height: 96)
                .clipShape(Circle())
        } else {
            Image("BrixNeutro")
                .resizable()
                .scaledToFit()
                .padding(10)
                .frame(width: 96, height: 96)
                .background(BryqoTheme.elevatedSurface, in: .circle)
                .overlay { Circle().strokeBorder(BryqoTheme.primary.opacity(0.6), lineWidth: 1.5) }
        }
    }

    // MARK: - Account

    private var account: some View {
        VStack(alignment: .leading, spacing: 0) {
            BryqoSectionTitle(title: "Conta")

            Button {
                newName = model.displayName
                isRenaming = true
            } label: {
                ValueRow(label: "Nome", value: model.displayName) { icon("pencil") }
            }
            .buttonStyle(PressScaleButtonStyle())
            .accessibilityHint("Editar nome")
            .alert("Como o Brix deve te chamar?", isPresented: $isRenaming) {
                TextField("Seu nome", text: $newName)
                Button("Cancelar", role: .cancel) {}
                Button("Salvar") { model.rename(to: newName) }
            }

            BryqoDivider()

            ValueRow(label: model.isEmailVerified == nil ? "Conta" : "E-mail cadastrado", value: model.accountName) {
                if let isVerified = model.isEmailVerified {
                    Text(isVerified ? "Verificado" : "Não verificado")
                        .font(.footnote.monospaced().bold())
                        .foregroundStyle(isVerified ? BryqoTheme.success : BryqoTheme.sun)
                        // Two words: at the accessibility sizes, one under the other.
                        .fixedSize(horizontal: !dynamicTypeSize.isAccessibilitySize, vertical: true)
                }
            }
            .accessibilityElement(children: .combine)

            if model.isEmailVerified == false {
                BryqoDivider()
                Button { Task { await model.resendEmailVerification() } } label: {
                    BryqoRow(title: "Reenviar o e-mail de confirmação", detail: model.emailVerification.message) {
                        icon("envelope")
                    }
                }
                .buttonStyle(PressScaleButtonStyle())
                .onChange(of: model.emailVerification) { _, status in announce(status.message) }
            }
        }
    }

    // MARK: - Subscription

    /// Changing plans, cancelling and refunds happen at the App Store.
    private func section(for subscription: (plan: String, detail: String, isPurchase: Bool)) -> some View {
        VStack(alignment: .leading, spacing: 0) {
            BryqoSectionTitle(title: "Assinatura")
            ValueRow(label: subscription.plan, value: subscription.detail) {}
                .accessibilityElement(children: .combine)
            if subscription.isPurchase {
                BryqoDivider()
                Button { isManagingSubscription = true } label: {
                    BryqoRow(title: "Gerenciar na App Store") { icon("arrow.up.right") }
                }
                .buttonStyle(PressScaleButtonStyle())
                .manageSubscriptionsSheet(isPresented: $isManagingSubscription)
                BryqoDivider()
                Button { isAskingForRefund = true } label: {
                    BryqoRow(title: "Pedir reembolso") { icon("chevron.right") }
                }
                .buttonStyle(PressScaleButtonStyle())
                .alert("Pedir reembolso", isPresented: $isAskingForRefund) {
                    Button("Ir para a Apple") { openURL(URL(string: "https://reportaproblem.apple.com/")!) }
                    Button("Enviar e-mail") {
                        openURL(URL(string: "mailto:contato@bryqo.com.br?subject=Reembolso%20do%20Bryqo")!)
                    }
                    Button("Fechar", role: .cancel) {}
                } message: {
                    Text("Você pode desistir em até 7 dias depois da compra. Quem recebe o pagamento e devolve o valor é a Apple, então o pedido é feito na página dela.\n\nSe precisar de ajuda, escreva para contato@bryqo.com.br.")
                }
            }
        }
    }

    // MARK: - Preferences

    private var preferences: some View {
        @Bindable var model = model
        return VStack(alignment: .leading, spacing: 0) {
            BryqoSectionTitle(title: "Preferências")

            Toggle(isOn: $model.remindersEnabled) {
                BryqoRow(title: "Lembrete diário", detail: "Avise quando a sequência estiver em risco") {}
            }
            .tint(BryqoTheme.primary)

            if model.isReminderBlocked { reminderBlocked }

            BryqoDivider()

            Button { isConfirmingReviewReset = true } label: {
                BryqoRow(title: "Recomeçar revisões", detail: "Limpa a agenda. Lições e XP continuam") {
                    icon("arrow.counterclockwise")
                }
            }
            .buttonStyle(PressScaleButtonStyle())
            .confirmationDialog(
                "Recomeçar as revisões?", isPresented: $isConfirmingReviewReset, titleVisibility: .visible
            ) {
                Button("Recomeçar revisões", role: .destructive) { model.resetReviews() }
            } message: {
                Text("A agenda de revisões será apagada. Suas lições concluídas e seu XP não mudam.")
            }

            BryqoDivider()

            if !isOutsideTabs {
                Button { model.restartOnboarding() } label: {
                    BryqoRow(title: "Rever onboarding", detail: "Refaça seus objetivos e seu plano") {
                        icon("chevron.right")
                    }
                }
                .buttonStyle(PressScaleButtonStyle())

                BryqoDivider()
            }

            Button { isConfirmingSignOut = true } label: {
                BryqoRow(title: "Sair da conta", tint: BryqoTheme.coral) {
                    icon("rectangle.portrait.and.arrow.right", tint: BryqoTheme.coral)
                }
            }
            .buttonStyle(PressScaleButtonStyle())
            .confirmationDialog("Sair da conta?", isPresented: $isConfirmingSignOut, titleVisibility: .visible) {
                Button("Sair", role: .destructive) { model.signOut() }
            } message: {
                Text("Seu progresso continua salvo neste aparelho. Para voltar a estudar, é só entrar de novo.")
            }
            .alert("Não deu para sair agora. Tente de novo.", isPresented: $model.signOutFailed) {}
        }
    }

    // MARK: - Privacy

    private var privacy: some View {
        VStack(alignment: .leading, spacing: 0) {
            BryqoSectionTitle(title: "Privacidade")
            Link(destination: URL(string: "https://bryqo.com.br/privacidade/")!) {
                BryqoRow(title: "Política de privacidade") { icon("arrow.up.right") }
            }
            BryqoDivider()
            Link(destination: URL(string: "https://bryqo.com.br/termos/")!) {
                BryqoRow(title: "Termos de uso") { icon("arrow.up.right") }
            }
            BryqoDivider()
            Button(action: downloadData) {
                BryqoRow(title: "Baixar meus dados", detail: model.exportStatus.message) { icon("square.and.arrow.down") }
            }
            .buttonStyle(PressScaleButtonStyle())
            .onChange(of: model.exportStatus) { _, status in
                if status != .idle { announce(status.message) }
            }
            .fileExporter(
                isPresented: $isSavingPersonalData, item: personalData, contentTypes: [.json],
                defaultFilename: PersonalDataFile.name, onCompletion: model.exportFinished
            )
            if model.canDeleteAccount {
                BryqoDivider()
                Button(action: model.deleteAccount) {
                    BryqoRow(title: "Excluir conta", tint: BryqoTheme.error) { icon("trash", tint: BryqoTheme.error) }
                }
                .buttonStyle(PressScaleButtonStyle())
            }
        }
    }

    private var reminderBlocked: some View {
        VStack(alignment: .leading, spacing: 0) {
            Text("As notificações estão bloqueadas. Libere nos Ajustes para receber o lembrete.")
                .font(.subheadline)
                .foregroundStyle(BryqoTheme.sun)
                .fixedSize(horizontal: false, vertical: true)
            Button {
                if let settings = URL(string: UIApplication.openNotificationSettingsURLString) { openURL(settings) }
            } label: {
                Text("Abrir Ajustes")
                    .font(.headline)
                    .foregroundStyle(BryqoTheme.primary)
                    .frame(minHeight: 44)
                    .contentShape(.rect)
            }
            .buttonStyle(PressScaleButtonStyle())
        }
        .onAppear {
            announce("As notificações estão bloqueadas. Libere nos Ajustes para receber o lembrete.")
        }
    }

    private func removePhoto() {
        // Otherwise picking the same photo again would change nothing.
        selectedPhotoItem = nil
        Task { await model.removePhoto() }
    }

    private func downloadData() {
        Task {
            guard let file = await model.gatherPersonalData() else { return }
            personalData = file
            isSavingPersonalData = true
        }
    }

    private func announce(_ message: String) {
        AccessibilityNotification.Announcement(message).post()
    }

    private func icon(_ name: String, tint: Color = BryqoTheme.textSecondary) -> some View {
        Image(systemName: name)
            .font(.subheadline.weight(.semibold))
            .foregroundStyle(tint)
            .accessibilityHidden(true)
    }
}

/// A small label above the value it names.
private struct ValueRow<Trailing: View>: View {
    let label: String
    let value: String
    @ViewBuilder let trailing: Trailing

    var body: some View {
        BryqoAdaptiveStack(spacing: BryqoTheme.Spacing.md) {
            VStack(alignment: .leading, spacing: 2) {
                Text(label)
                    .font(.footnote.weight(.semibold))
                    .foregroundStyle(BryqoTheme.textSecondary)
                Text(value)
                    .font(.headline)
                    .foregroundStyle(BryqoTheme.textPrimary)
            }
            .multilineTextAlignment(.leading)
            .fixedSize(horizontal: false, vertical: true)
            .frame(maxWidth: .infinity, alignment: .leading)
            trailing
        }
        .padding(.vertical, 14)
        .contentShape(.rect)
    }
}

#Preview {
    ProfileView(appState: BryqoAppState(inMemory: true))
}

import SwiftUI

/// Sign in or create an account, on one screen: with Google and Apple it's the same tap.
struct EntryView: View {
    @State private var model: EntryModel
    /// Set when the person came from "Já tenho conta" and can still go back to the onboarding.
    private let onBack: (() -> Void)?

    @State private var showsEmail = false
    @Environment(\.dynamicTypeSize) private var dynamicTypeSize
    @ScaledMetric(relativeTo: .title2) private var markSize = 28.0

    init(model: EntryModel, onBack: (() -> Void)? = nil) {
        _model = State(initialValue: model)
        self.onBack = onBack
    }

    var body: some View {
        NavigationStack {
            GeometryReader { proxy in
                // On a wide screen Brix has the left side to himself.
                let isBeside = proxy.size.isWide && !dynamicTypeSize.isAccessibilitySize
                ScrollView {
                    VStack(spacing: 0) {
                        Spacer(minLength: BryqoTheme.Spacing.xxxl)
                        actions
                    }
                    .frame(maxWidth: 440, minHeight: proxy.size.height)
                    .frame(maxWidth: .infinity)
                    .padding(.leading, isBeside ? proxy.size.width * 0.42 : 0)
                }
                .scrollBounceBehavior(.basedOnSize)
                .scrollIndicators(.hidden)
            }
            .background { ValleyBackdrop() }
            .toolbar {
                if let onBack {
                    ToolbarItem(placement: .topBarLeading) {
                        Button("Voltar", systemImage: "chevron.left", action: onBack)
                            .disabled(model.isBusy)
                            .tint(EntryPalette.text)
                    }
                }
            }
            .toolbarVisibility(onBack == nil ? .hidden : .visible, for: .navigationBar)
            .navigationDestination(isPresented: $showsEmail) {
                EmailEntryView(
                    model: model,
                    mode: onBack != nil || model.lastUsed != nil ? .signIn : .create
                )
            }
        }
        .sensoryFeedback(.error, trigger: model.failureCount)
    }

    private var actions: some View {
        VStack(spacing: BryqoTheme.Spacing.lg) {
            HStack(spacing: BryqoTheme.Spacing.sm) {
                Image(decorative: "BrixAcenando")
                    .resizable()
                    .scaledToFit()
                    .frame(width: markSize, height: markSize)
                Text("bryqo.")
                    .font(.system(.title2, design: .rounded).bold())
                    .foregroundStyle(EntryPalette.text)
            }
            .accessibilityElement(children: .ignore)
            .accessibilityLabel("Bryqo")
            .accessibilityAddTraits(.isHeader)

            Text("Sua conta guarda seu progresso, suas revisões e sua sequência em todos os seus aparelhos.")
                .font(.system(.subheadline, design: .rounded))
                .foregroundStyle(EntryPalette.text)
                .multilineTextAlignment(.center)
                .fixedSize(horizontal: false, vertical: true)
                .padding(.bottom, BryqoTheme.Spacing.sm)

            if let message = model.errorMessage, !showsEmail {
                EntryErrorLabel(message: message)
                    .padding(.bottom, BryqoTheme.Spacing.xs)
            }

            EntryProviderButton(
                provider: .google,
                isLoading: model.attempt == .signingIn(.google),
                isLastUsed: model.lastUsed == .google,
                action: continueWithGoogle
            )
            EntryProviderButton(
                provider: .apple,
                isLoading: model.attempt == .signingIn(.apple),
                isLastUsed: model.lastUsed == .apple,
                action: continueWithApple
            )

            Button(action: openEmail) {
                HStack(spacing: BryqoTheme.Spacing.sm) {
                    Text("Continuar com e-mail")
                        .multilineTextAlignment(.center)
                        .font(.system(.headline, design: .rounded))
                        .foregroundStyle(EntryPalette.textSecondary)
                    if model.lastUsed == .email { LastUsedBadge() }
                }
                .frame(maxWidth: .infinity, minHeight: 44)
                .contentShape(.rect)
            }
            .buttonStyle(PressScaleButtonStyle())

            EntryLegalText()
                .padding(.top, BryqoTheme.Spacing.xs)
        }
        .disabled(model.isBusy)
        .padding(.horizontal, BryqoTheme.Spacing.xl)
        .padding(.bottom, BryqoTheme.Spacing.md)
    }

    // Not tied to the view's lifetime on purpose: signing in replaces this screen, and the
    // backup sync that follows must still finish.
    private func continueWithGoogle() {
        Task { await model.continueWithGoogle() }
    }

    private func continueWithApple() {
        Task { await model.continueWithApple() }
    }

    private func openEmail() {
        model.dismissError()
        showsEmail = true
    }
}

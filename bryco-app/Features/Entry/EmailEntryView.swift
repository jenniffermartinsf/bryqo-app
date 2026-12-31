import SwiftUI

/// Create an account or sign in with e-mail and password.
struct EmailEntryView: View {
    private enum Field { case email, password }

    let model: EntryModel

    @State private var form: EmailForm
    /// Errors show only after the first try, not while the person is still typing.
    @State private var checkedFields: Set<Field> = []
    @State private var showsPassword = false
    @State private var resetSent = false
    @State private var invalidTries = 0
    @FocusState private var focus: Field?
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    init(model: EntryModel, mode: EmailForm.Mode) {
        self.model = model
        _form = State(initialValue: EmailForm(mode: mode))
    }

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: BryqoTheme.Spacing.xl) {
                Text(isCreating ? "Crie sua conta" : "Entre na sua conta")
                    .font(.system(.largeTitle, design: .rounded).bold())
                    .foregroundStyle(EntryPalette.text)
                    .accessibilityAddTraits(.isHeader)

                fields
                    .phaseAnimator([0.0, -8, 8, -4, 0], trigger: shakes) { view, offset in
                        view.offset(x: reduceMotion ? 0 : offset)
                    } animation: { _ in
                        .easeInOut(duration: 0.07)
                    }

                if let message = model.errorMessage { EntryErrorLabel(message: message) }

                Button(action: submit) {
                    HStack(spacing: BryqoTheme.Spacing.md) {
                        if model.isBusy { ProgressView().tint(EntryPalette.onLeaf) }
                        Text(submitTitle)
                    }
                }
                .buttonStyle(EntryButtonStyle(kind: .primary))

                Button(action: switchMode) {
                    Text(isCreating ? "Já tenho conta" : "Criar uma conta")
                        .font(.system(.headline, design: .rounded))
                        .foregroundStyle(EntryPalette.textSecondary)
                        .frame(maxWidth: .infinity, minHeight: 44)
                        .contentShape(.rect)
                }
                .buttonStyle(PressScaleButtonStyle())
            }
            .padding(BryqoTheme.Spacing.xl)
            .frame(maxWidth: 440)
            .frame(maxWidth: .infinity)
        }
        .scrollDismissesKeyboard(.interactively)
        .background(EntryPalette.night.ignoresSafeArea())
        .navigationBarTitleDisplayMode(.inline)
        .disabled(model.isBusy)
        .navigationBarBackButtonHidden(model.isBusy)
        .sensoryFeedback(.error, trigger: invalidTries)
        .onChange(of: form) {
            model.dismissError()
            resetSent = false
        }
        .onDisappear(perform: model.dismissError)
        .onAppear { focus = .email }
    }

    private var fields: some View {
        VStack(alignment: .leading, spacing: BryqoTheme.Spacing.lg) {
            EntryField(title: "E-mail", error: checkedFields.contains(.email) ? form.emailError : nil) {
                TextField("E-mail", text: $form.email, prompt: Text(verbatim: "voce@exemplo.com"))
                    .accessibilityLabel("E-mail")
                    .keyboardType(.emailAddress)
                    .textContentType(.username)
                    .textInputAutocapitalization(.never)
                    .autocorrectionDisabled()
                    .submitLabel(.next)
                    .focused($focus, equals: .email)
                    .onSubmit { focus = .password }
            }

            EntryField(title: "Senha", error: checkedFields.contains(.password) ? form.passwordError : nil) {
                HStack {
                    Group {
                        if showsPassword {
                            TextField("Senha", text: $form.password, prompt: passwordPrompt)
                                .textInputAutocapitalization(.never)
                                .autocorrectionDisabled()
                        } else {
                            SecureField("Senha", text: $form.password, prompt: passwordPrompt)
                        }
                    }
                    .accessibilityLabel("Senha")
                    .textContentType(isCreating ? .newPassword : .password)
                    .submitLabel(.go)
                    .focused($focus, equals: .password)
                    .onSubmit(submit)

                    Button(
                        showsPassword ? "Esconder senha" : "Mostrar senha",
                        systemImage: showsPassword ? "eye.slash" : "eye",
                        action: togglePassword
                    )
                    .labelStyle(.iconOnly)
                    .foregroundStyle(EntryPalette.textSecondary)
                    .frame(minWidth: 44, minHeight: 44)
                    .contentShape(.rect)
                }
            }

            if !isCreating {
                if resetSent {
                    Label("Se esse e-mail tiver uma conta, o link para criar outra senha chega em instantes.",
                          systemImage: "checkmark.circle.fill")
                        .font(.subheadline)
                        .foregroundStyle(EntryPalette.leaf)
                } else {
                    Button("Esqueci a senha", action: resetPassword)
                        .font(.system(.subheadline, design: .rounded).bold())
                        .foregroundStyle(EntryPalette.leaf)
                        .frame(minHeight: 44)
                }
            }
        }
    }

    private var isCreating: Bool { form.mode == .create }
    private var shakes: Int { invalidTries + model.failureCount }

    private var passwordPrompt: Text? {
        isCreating ? Text("Mínimo \(EmailForm.minimumPasswordLength) caracteres") : nil
    }

    private var submitTitle: String {
        switch (model.isBusy, isCreating) {
        case (true, true): "Criando conta…"
        case (true, false): "Entrando…"
        case (false, true): "Criar conta"
        case (false, false): "Entrar"
        }
    }

    private func submit() {
        checkedFields = [.email, .password]
        guard form.isValid else {
            invalidTries += 1
            focus = form.emailError == nil ? .password : .email
            return
        }
        focus = nil
        // Outlives the screen on purpose: see `EntryView`.
        Task {
            if isCreating {
                await model.createAccount(email: form.trimmedEmail, password: form.password)
            } else {
                await model.signIn(email: form.trimmedEmail, password: form.password)
            }
        }
    }

    private func resetPassword() {
        guard form.emailError == nil else {
            checkedFields = [.email]
            invalidTries += 1
            focus = .email
            return
        }
        Task { resetSent = await model.sendPasswordReset(to: form.trimmedEmail) }
    }

    private func switchMode() {
        checkedFields = []
        form.mode = isCreating ? .signIn : .create
    }

    private func togglePassword() {
        showsPassword.toggle()
        focus = .password
    }
}

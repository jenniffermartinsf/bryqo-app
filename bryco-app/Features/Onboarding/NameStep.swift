import SwiftUI

struct NameStep: View {
    @Binding var name: String
    let onSubmit: () -> Void

    @FocusState private var isFocused: Bool

    private var trimmedName: String { name.trimmingCharacters(in: .whitespacesAndNewlines) }

    var body: some View {
        OnboardingStepBody {
            OnboardingTitle(text: "Como podemos te chamar?")
            OnboardingDescription(text: "É assim que o Brix vai falar com você.")

            Text("Seu nome")
                .font(.subheadline.bold())
                .foregroundStyle(BryqoTheme.textSecondary)
                .accessibilityHidden(true)
                .padding(.top, 24)
            field
                .padding(.top, BryqoTheme.Spacing.sm)

            if !trimmedName.isEmpty {
                greeting
                    .padding(.top, BryqoTheme.Spacing.md)
                    .transition(.opacity)
            }
        }
        .animation(.easeOut(duration: 0.2), value: trimmedName.isEmpty)
    }

    private var field: some View {
        let shape = RoundedRectangle(cornerRadius: BryqoTheme.Radius.input)
        return TextField("Seu nome", text: $name, prompt: Text(verbatim: ""))
            .font(.body.weight(.semibold))
            .foregroundStyle(BryqoTheme.textPrimary)
            .textContentType(.givenName)
            .textInputAutocapitalization(.words)
            .autocorrectionDisabled()
            .submitLabel(.continue)
            .focused($isFocused)
            .accessibilityLabel("Seu nome")
            .onSubmit(onSubmit)
            .padding(.horizontal, BryqoTheme.Spacing.lg)
            .frame(minHeight: 52)
            .background(BryqoTheme.surface, in: shape)
            .overlay {
                shape.strokeBorder(isFocused ? BryqoTheme.river : BryqoTheme.border, lineWidth: isFocused ? 1.5 : 1)
            }
            .contentShape(shape)
            .onTapGesture { isFocused = true }
    }

    private var greeting: some View {
        let shape = RoundedRectangle(cornerRadius: 14)
        return HStack(spacing: BryqoTheme.Spacing.sm) {
            Image(decorative: "BryqoLogo")
                .resizable()
                .scaledToFill()
                .frame(width: 24, height: 24)
                .clipShape(.circle)
            Text("Prazer, \(trimmedName)! Vamos montar o seu plano.")
                .font(.subheadline)
                .foregroundStyle(PromiseColors.body)
                .fixedSize(horizontal: false, vertical: true)
                .frame(maxWidth: .infinity, alignment: .leading)
        }
        .padding(.horizontal, 12)
        .padding(.vertical, 10)
        .background(BryqoTheme.option, in: shape)
        .overlay { shape.strokeBorder(PromiseColors.insetBorder) }
    }
}

#Preview {
    @Previewable @State var name = "Jenni"
    BryqoScreen { NameStep(name: $name) {} }
}

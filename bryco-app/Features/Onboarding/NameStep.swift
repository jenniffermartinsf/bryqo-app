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

            field
                .padding(.top, 24)

            if !trimmedName.isEmpty {
                greeting
                    .padding(.top, BryqoTheme.Spacing.md)
                    .transition(.opacity)
            }
        }
        .animation(.easeOut(duration: 0.2), value: trimmedName.isEmpty)
    }

    private var field: some View {
        VStack(spacing: BryqoTheme.Spacing.sm) {
            TextField("Seu nome", text: $name, prompt: Text("Seu nome").foregroundStyle(BryqoTheme.textSecondary))
                .font(.title2.bold())
                .foregroundStyle(BryqoTheme.textPrimary)
                .textContentType(.givenName)
                .textInputAutocapitalization(.words)
                .autocorrectionDisabled()
                .submitLabel(.continue)
                .focused($isFocused)
                .accessibilityLabel("Seu nome")
                .onSubmit(onSubmit)
                .frame(minHeight: 44)
            Capsule()
                .fill(isFocused || !trimmedName.isEmpty ? BryqoTheme.primary : BryqoTheme.stone)
                .frame(height: 2)
        }
        .contentShape(.rect)
        .onTapGesture { isFocused = true }
        .animation(.easeOut(duration: 0.18), value: isFocused)
    }

    private var greeting: some View {
        HStack(spacing: BryqoTheme.Spacing.md) {
            BrixAvatar(mood: .happy, size: 36)
            Text("Prazer, \(trimmedName)! Vamos construir seu vale.")
                .font(.subheadline)
                .foregroundStyle(OnboardingPalette.body)
                .fixedSize(horizontal: false, vertical: true)
                .frame(maxWidth: .infinity, alignment: .leading)
        }
    }
}

#Preview {
    @Previewable @State var name = "Jenni"
    BryqoScreen { NameStep(name: $name) {} }
}

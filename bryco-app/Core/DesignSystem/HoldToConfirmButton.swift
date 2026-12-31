import SwiftUI

/// For what can't be undone: the button fills while it's held, and letting go early cancels.
/// With VoiceOver, Switch Control or Voice Control, a tap asks for confirmation instead.
struct HoldToConfirmButton: View {
    let title: String
    let workingTitle: String
    /// The button of the confirmation that replaces holding.
    let confirmation: String
    let isWorking: Bool
    let action: () -> Void

    private static let duration = 1.5

    @State private var isHolding = false
    @State private var isConfirming = false

    var body: some View {
        let shape = RoundedRectangle(cornerRadius: BryqoTheme.Radius.button)
        HStack(spacing: BryqoTheme.Spacing.sm) {
            if isWorking { ProgressView().tint(BryqoTheme.textPrimary) }
            Text(isWorking ? workingTitle : title)
                .font(.headline.bold())
                .multilineTextAlignment(.center)
                .fixedSize(horizontal: false, vertical: true)
        }
        .foregroundStyle(BryqoTheme.textPrimary)
        .padding(.horizontal, BryqoTheme.Spacing.lg)
        .padding(.vertical, BryqoTheme.Spacing.md)
        .frame(maxWidth: .infinity, minHeight: 54)
        .background {
            Self.fill
                .scaleEffect(x: isHolding || isWorking ? 1 : 0, anchor: .leading)
                .animation(isHolding ? .linear(duration: Self.duration) : .easeOut(duration: 0.2), value: isHolding)
        }
        .background(BryqoTheme.elevatedSurface)
        .clipShape(shape)
        .overlay { shape.strokeBorder(BryqoTheme.error, lineWidth: 1.5) }
        .contentShape(shape)
        .onLongPressGesture(minimumDuration: Self.duration, maximumDistance: 60, perform: action) { isHolding = $0 }
        .allowsHitTesting(!isWorking)
        .sensoryFeedback(.impact(weight: .medium), trigger: isHolding) { _, isHolding in isHolding }
        .sensoryFeedback(.warning, trigger: isWorking) { _, isWorking in isWorking }
        .accessibilityElement(children: .ignore)
        .accessibilityLabel(isWorking ? workingTitle : confirmation)
        .accessibilityAddTraits(.isButton)
        .accessibilityAction { if !isWorking { isConfirming = true } }
        .confirmationDialog(confirmation, isPresented: $isConfirming, titleVisibility: .visible) {
            Button(confirmation, role: .destructive, action: action)
        } message: {
            Text("Não dá para desfazer.")
        }
    }

    /// Dark enough for the light text over it.
    private static let fill = Color(hex: 0x8C1D18)
}

#Preview {
    HoldToConfirmButton(
        title: "Segure para excluir", workingTitle: "Excluindo…", confirmation: "Excluir", isWorking: false
    ) {}
    .padding()
    .background(BryqoTheme.background)
}

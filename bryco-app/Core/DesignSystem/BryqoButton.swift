import SwiftUI

/// What the main button is doing. Pressed is the sixth state, and belongs to the button's style.
enum BryqoButtonState: Equatable {
    case normal
    case loading
    case success
    case error
    /// Can't be tapped yet. The button says what is missing instead of its title.
    case disabled(missing: String)

    var isTappable: Bool {
        switch self {
        case .normal, .success, .error: true
        case .loading, .disabled: false
        }
    }
}

/// The raised button of each screen's main action. Its face sinks onto the edge when pressed, and
/// it grows with the text instead of clipping it.
struct BryqoPrimaryButton: View {
    let title: String
    var state: BryqoButtonState = .normal
    /// Only for a celebration with its own colour; everywhere else the state picks it.
    var color: Color?
    let action: () -> Void

    var body: some View {
        Button(action: action) {
            HStack(spacing: BryqoTheme.Spacing.sm) {
                if state == .loading {
                    ProgressView().tint(ink)
                }
                Text(label)
                    .font(.headline.bold())
                    .multilineTextAlignment(.center)
                    // On a low screen the text above scrolls; what the button says is never cut.
                    .fixedSize(horizontal: false, vertical: true)
            }
            .foregroundStyle(ink)
        }
        .buttonStyle(RaisedButtonStyle(face: face, edge: edge))
        .disabled(!state.isTappable)
        .accessibilityValue(state == .loading ? "Carregando" : "")
    }

    private var label: String {
        if case .disabled(let missing) = state { missing } else { title }
    }

    private var face: Color {
        switch state {
        case .disabled: BryqoTheme.elevatedSurface
        case .error: BryqoTheme.error
        case .normal, .loading, .success: color ?? BryqoTheme.primary
        }
    }

    private var edge: Color {
        face == BryqoTheme.primary ? BryqoTheme.primaryShadow : face.shadowed
    }

    private var ink: Color {
        switch state {
        case .disabled: BryqoTheme.optionIcon
        case .error: Color(hex: 0x2B0605)
        case .normal, .loading, .success: BryqoTheme.onPrimary
        }
    }
}

private struct RaisedButtonStyle: ButtonStyle {
    let face: Color
    let edge: Color

    private static let depth: CGFloat = 4

    func makeBody(configuration: Configuration) -> some View {
        let shape = RoundedRectangle(cornerRadius: BryqoTheme.Radius.button)
        configuration.label
            .padding(.horizontal, BryqoTheme.Spacing.lg)
            .padding(.vertical, BryqoTheme.Spacing.md)
            .frame(maxWidth: .infinity, minHeight: 50)
            .background(face, in: shape)
            .offset(y: configuration.isPressed ? Self.depth : 0)
            .background { shape.fill(edge).offset(y: Self.depth) }
            .padding(.bottom, Self.depth)
            .contentShape(shape)
            .animation(.spring(response: 0.12, dampingFraction: 0.85), value: configuration.isPressed)
    }
}

/// The other way forward, under the main button.
struct BryqoTextButton: View {
    let title: String
    var tint: Color = BryqoTheme.textSecondary
    let action: () -> Void

    var body: some View {
        Button(action: action) {
            Text(title)
                .font(.subheadline.weight(.semibold))
                .foregroundStyle(tint)
                .multilineTextAlignment(.center)
                .frame(maxWidth: .infinity, minHeight: 44)
                .contentShape(.rect)
        }
        .buttonStyle(PressScaleButtonStyle())
    }
}

/// The X of the full-screen flows.
struct BryqoCloseButton: View {
    let label: String
    let action: () -> Void

    var body: some View {
        Button(action: action) {
            Image(systemName: "xmark")
                .font(.headline)
                .foregroundStyle(BryqoTheme.textPrimary)
                .frame(width: 44, height: 44)
                .contentShape(.rect)
        }
        .buttonStyle(.plain)
        // The button doesn't grow with the text, so its icon doesn't either.
        .dynamicTypeSize(...DynamicTypeSize.xLarge)
        .accessibilityLabel(label)
    }
}

/// Cards and options shrink a little under the finger.
struct PressScaleButtonStyle: ButtonStyle {
    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .scaleEffect(configuration.isPressed ? 0.97 : 1.0)
            .animation(.spring(response: 0.15, dampingFraction: 0.8), value: configuration.isPressed)
    }
}

#Preview {
    VStack(spacing: 16) {
        BryqoPrimaryButton(title: "Continuar construindo") {}
        BryqoPrimaryButton(title: "Verificar", state: .disabled(missing: "Escolha uma resposta")) {}
        BryqoPrimaryButton(title: "Entrar", state: .loading) {}
        BryqoPrimaryButton(title: "Continuar", state: .success) {}
        BryqoPrimaryButton(title: "Continuar", state: .error) {}
    }
    .padding()
    .background(BryqoTheme.background)
}

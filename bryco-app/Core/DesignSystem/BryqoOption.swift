import SwiftUI

/// How an answer option looks: at rest, chosen, and right or wrong once the answer is checked.
enum BryqoOptionState {
    case idle, selected, correct, wrong

    init(isSelected: Bool, isCorrect: Bool, hasAnswered: Bool) {
        self = switch (hasAnswered, isSelected, isCorrect) {
        case (true, _, true): .correct
        case (true, true, false): .wrong
        case (false, true, _): .selected
        default: .idle
        }
    }

    var fill: Color {
        switch self {
        case .idle: BryqoTheme.option
        case .selected: BryqoTheme.river.opacity(0.16)
        case .correct: BryqoTheme.success.opacity(0.12)
        case .wrong: BryqoTheme.error.opacity(0.10)
        }
    }

    var border: Color { self == .idle ? BryqoTheme.optionBorder : tint }

    var tint: Color {
        switch self {
        case .idle: BryqoTheme.optionIcon
        case .selected: BryqoTheme.river
        case .correct: BryqoTheme.success
        case .wrong: BryqoTheme.error
        }
    }

    var icon: String {
        switch self {
        case .idle: "circle"
        case .selected: "largecircle.fill.circle"
        case .correct: "checkmark.circle.fill"
        case .wrong: "xmark.circle.fill"
        }
    }

    var accessibilityValue: String {
        switch self {
        case .idle, .selected: ""
        case .correct: "resposta certa"
        case .wrong: "resposta errada"
        }
    }
}

extension View {
    /// The box of an option, whatever is inside it.
    func bryqoOptionBox(_ state: BryqoOptionState) -> some View {
        let shape = RoundedRectangle(cornerRadius: BryqoTheme.Radius.input)
        return background(state.fill, in: shape)
            .overlay { shape.strokeBorder(state.border, lineWidth: state == .idle ? 1 : 2) }
            .contentShape(shape)
            .animation(.easeOut(duration: 0.18), value: state)
    }
}

/// One option per line. In an ordering question, `order` is its place in the sequence.
struct BryqoOption: View {
    let text: String
    let state: BryqoOptionState
    var order: Int?
    var isCode = false
    let action: () -> Void

    @ScaledMetric(relativeTo: .headline) private var orderSize: CGFloat = 24

    var body: some View {
        Button(action: action) {
            HStack(spacing: BryqoTheme.Spacing.md) {
                if let order {
                    Text("\(order)")
                        .font(.subheadline.bold())
                        .foregroundStyle(BryqoTheme.background)
                        .frame(width: orderSize, height: orderSize)
                        .background(state.tint, in: .circle)
                } else {
                    Image(systemName: state.icon)
                        .font(.title3)
                        .foregroundStyle(state.tint)
                        .contentTransition(.symbolEffect(.replace))
                }
                Text(text)
                    .font(isCode ? .body.monospaced() : .body)
                    .foregroundStyle(BryqoTheme.textPrimary)
                    .multilineTextAlignment(.leading)
                    .frame(maxWidth: .infinity, alignment: .leading)
            }
            .padding(.horizontal, 14)
            .padding(.vertical, BryqoTheme.Spacing.md)
            .frame(minHeight: 56)
            .bryqoOptionBox(state)
        }
        .buttonStyle(PressScaleButtonStyle())
        .accessibilityElement(children: .ignore)
        .accessibilityAddTraits(state == .selected || order != nil ? [.isButton, .isSelected] : .isButton)
        .accessibilityLabel(text)
        .accessibilityValue([order.map { "\($0)º" }, state.accessibilityValue].compactMap { $0 }.joined(separator: " "))
    }
}

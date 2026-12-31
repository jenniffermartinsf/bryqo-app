import BryqoDomain
import SwiftUI

/// The function being built, line by line. A tap selects a line and opens its tools below it.
struct CodeEditor: View {
    let workspace: Workspace
    /// The line the last run stopped at.
    let problemLine: Int?
    let onEdit: ((inout Workspace) -> Void) -> Void

    /// Where to scroll to show a line.
    static func lineId(_ line: Int) -> String { "line-\(line)" }

    var body: some View {
        VStack(alignment: .leading, spacing: 2) {
            WrapLayout {
                ForEach(
                    Array(CodeHighlighter.pseudocode.words(workspace.challenge.function.header).enumerated()), id: \.offset
                ) { Text($0.element) }
            }
            .padding(.horizontal, BryqoTheme.Spacing.sm)
            .padding(.vertical, BryqoTheme.Spacing.xs)
            .accessibilityElement(children: .ignore)
            .accessibilityLabel(workspace.challenge.function.header)

            if workspace.lines.isEmpty {
                Text("Toque nos blocos para montar a função. Alguns não servem.")
                    .font(.subheadline)
                    .foregroundStyle(BryqoTheme.textSecondary)
                    .padding(.horizontal, BryqoTheme.Spacing.sm)
                    .padding(.vertical, BryqoTheme.Spacing.lg)
            }
            ForEach(Array(workspace.lines.enumerated()), id: \.element.blockId) { index, line in
                if let block = workspace.challenge.block(line.blockId) {
                    CodeLine(
                        number: index + 1, block: block, line: line,
                        isSelected: workspace.selected == index, hasProblem: problemLine == index,
                        onSelect: { onEdit { $0.select(index) } },
                        onChoose: { value, gap in onEdit { $0.choose(value, line: index, gap: gap) } }
                    )
                    .id(Self.lineId(index))
                    if workspace.selected == index { LineTools(workspace: workspace, onEdit: onEdit) }
                }
            }
        }
        .font(.subheadline.monospaced())
        .padding(BryqoTheme.Spacing.sm)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(CodeSnippetView.background, in: .rect(cornerRadius: 14))
        .overlay { RoundedRectangle(cornerRadius: 14).strokeBorder(BryqoTheme.border) }
    }
}

private struct CodeLine: View {
    let number: Int
    let block: CodeBlock
    let line: PlacedBlock
    let isSelected: Bool
    let hasProblem: Bool
    let onSelect: () -> Void
    let onChoose: (String, Int) -> Void

    @Environment(\.dynamicTypeSize) private var dynamicTypeSize

    var body: some View {
        WrapLayout {
            CodeWords(block: block) { gap in
                GapMenu(options: block.gaps[gap], choice: line.choices[gap]) { onChoose($0, gap) }
            }
        }
        // Only the gaps take taps: the rest of the line belongs to the button behind it.
        .padding(.horizontal, BryqoTheme.Spacing.sm)
        .frame(maxWidth: .infinity, minHeight: 44, alignment: .leading)
        .background {
            Button(action: onSelect) {
                RoundedRectangle(cornerRadius: 10)
                    .fill(hasProblem ? BryqoTheme.error.opacity(0.16) : isSelected ? BryqoTheme.elevatedSurface : .clear)
                    .strokeBorder(hasProblem ? BryqoTheme.error : isSelected ? BryqoTheme.primary : .clear)
                    .contentShape(.rect)
            }
            .buttonStyle(.plain)
            .accessibilityLabel(block.fill(line.choices.map { $0 ?? "lacuna" }))
            .accessibilityValue("linha \(number), nível \(line.indent)")
            .accessibilityAddTraits(isSelected ? .isSelected : [])
        }
        // Large text needs the width more than the depth.
        .padding(.leading, CGFloat(line.indent + 1) * (dynamicTypeSize.isAccessibilitySize ? 8 : 20))
    }
}

/// A gap to fill: it shows the choice, or a question mark while there is none.
private struct GapMenu: View {
    let options: [String]
    let choice: String?
    let onChoose: (String) -> Void

    var body: some View {
        Menu {
            ForEach(options, id: \.self) { option in
                Button(option) { onChoose(option) }
            }
        } label: {
            GapLabel(text: choice)
                .frame(minWidth: 44, minHeight: 44)
                .contentShape(.rect)
        }
        .accessibilityLabel(choice.map { "Lacuna: \($0). Toque para trocar." } ?? "Lacuna vazia. Toque para escolher.")
    }
}

/// Solid while it waits for a choice; then, the choice in the same amber.
struct GapLabel: View {
    var text: String?

    var body: some View {
        Text(text ?? "?")
            .fontWeight(.bold)
            .foregroundStyle(text == nil ? Color(hex: 0x241A02) : BryqoTheme.sun)
            .padding(.horizontal, text == nil ? 14 : 8)
            .padding(.vertical, 3)
            .background(text == nil ? BryqoTheme.sun : Color(hex: 0x2C2413), in: .rect(cornerRadius: 7))
    }
}

private struct LineTools: View {
    let workspace: Workspace
    let onEdit: ((inout Workspace) -> Void) -> Void

    var body: some View {
        HStack(spacing: BryqoTheme.Spacing.xs) {
            tool("Mover para cima", "arrow.up", isEnabled: workspace.canMove(by: -1)) { $0.move(by: -1) }
            tool("Mover para baixo", "arrow.down", isEnabled: workspace.canMove(by: 1)) { $0.move(by: 1) }
            tool("Tirar recuo", "decrease.indent", isEnabled: workspace.canIndent(by: -1)) { $0.indent(by: -1) }
            tool("Recuar", "increase.indent", isEnabled: workspace.canIndent(by: 1)) { $0.indent(by: 1) }
            Spacer(minLength: 0)
            tool("Remover linha", "trash", isEnabled: true, tint: BryqoTheme.coral) { $0.remove() }
        }
        // The buttons don't grow with the text, so their icons don't either.
        .dynamicTypeSize(...DynamicTypeSize.xLarge)
    }

    private func tool(
        _ name: String, _ icon: String, isEnabled: Bool, tint: Color = BryqoTheme.textPrimary,
        change: @escaping (inout Workspace) -> Void
    ) -> some View {
        Button { onEdit(change) } label: {
            Image(systemName: icon)
                .font(.headline)
                .foregroundStyle(isEnabled ? tint : BryqoTheme.stone.opacity(0.5))
                .frame(width: 48, height: 44)
                .contentShape(.rect)
        }
        .buttonStyle(PressScaleButtonStyle())
        .disabled(!isEnabled)
        .accessibilityLabel(name)
    }
}

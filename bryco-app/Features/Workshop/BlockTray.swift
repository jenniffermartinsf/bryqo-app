import BryqoDomain
import SwiftUI

/// The blocks to build with. The ones in the code leave an empty slot, so the others don't move.
struct BlockTray: View {
    let blocks: [CodeBlock]
    let workspace: Workspace
    let onAdd: (String) -> Void

    var body: some View {
        WrapLayout(spacing: BryqoTheme.Spacing.sm, lineSpacing: BryqoTheme.Spacing.sm) {
            ForEach(blocks) { block in
                let isPlaced = workspace.isPlaced(block.id)
                Button { onAdd(block.id) } label: {
                    WrapLayout {
                        CodeWords(block: block) { _ in GapLabel() }
                    }
                    .font(.subheadline.monospaced())
                    .padding(.horizontal, BryqoTheme.Spacing.md)
                    .padding(.vertical, BryqoTheme.Spacing.sm)
                    .frame(minHeight: 44)
                    .opacity(isPlaced ? 0 : 1)
                    .background(isPlaced ? .clear : BryqoTheme.elevatedSurface, in: .rect(cornerRadius: 12))
                    .overlay {
                        RoundedRectangle(cornerRadius: 12)
                            .strokeBorder(Color(hex: 0x3C433C), style: StrokeStyle(dash: isPlaced ? [4, 4] : []))
                    }
                }
                .buttonStyle(PressScaleButtonStyle())
                .disabled(isPlaced)
                .accessibilityLabel(block.fill(block.gaps.map { _ in "lacuna" }))
                .accessibilityHint("Adicionar ao código")
                .accessibilityHidden(isPlaced)
            }
        }
    }
}

import SwiftUI

extension View {
    /// The standard card: a surface with a thin border and round corners.
    func bryqoCard(
        padding: CGFloat = BryqoTheme.Spacing.lg,
        fill: Color = BryqoTheme.surface,
        border: Color = BryqoTheme.border
    ) -> some View {
        let shape = RoundedRectangle(cornerRadius: BryqoTheme.Radius.card)
        return self
            .padding(padding)
            .background(fill, in: shape)
            .overlay { shape.strokeBorder(border) }
    }
}

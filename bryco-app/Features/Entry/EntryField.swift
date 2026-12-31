import SwiftUI

/// Look shared by the e-mail and password fields: label, box and the error below it.
struct EntryField<Field: View>: View {
    let title: String
    let error: String?
    @ViewBuilder let field: Field

    var body: some View {
        VStack(alignment: .leading, spacing: BryqoTheme.Spacing.sm) {
            Text(title)
                .font(.system(.subheadline, design: .rounded).bold())
                .foregroundStyle(EntryPalette.textSecondary)
                .accessibilityHidden(true)

            field
                .font(.body)
                .foregroundStyle(EntryPalette.text)
                .tint(EntryPalette.leaf)
                .padding(.horizontal, BryqoTheme.Spacing.lg)
                .frame(minHeight: 52)
                .background(EntryPalette.stone.opacity(0.7), in: .rect(cornerRadius: BryqoTheme.Radius.input))
                .overlay {
                    RoundedRectangle(cornerRadius: BryqoTheme.Radius.input)
                        .strokeBorder(error == nil ? EntryPalette.stoneEdge : EntryPalette.error)
                }

            if let error { EntryErrorLabel(message: error) }
        }
    }
}

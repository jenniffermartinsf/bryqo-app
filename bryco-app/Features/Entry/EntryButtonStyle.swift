import SwiftUI

/// The two solid buttons of the entry screens: a raised green one for the main action and a
/// flat dark one. Both sink slightly under the finger.
struct EntryButtonStyle: ButtonStyle {
    enum Kind { case primary, secondary }

    let kind: Kind

    @Environment(\.isEnabled) private var isEnabled

    private static let depth: Double = 4

    func makeBody(configuration: Configuration) -> some View {
        let shape = RoundedRectangle(cornerRadius: 18)
        let isRaised = kind == .primary
        let sinks = isRaised && configuration.isPressed

        configuration.label
            .font(.system(.headline, design: .rounded))
            .foregroundStyle(isRaised ? EntryPalette.onLeaf : EntryPalette.text)
            .padding(.horizontal, BryqoTheme.Spacing.lg)
            .padding(.vertical, BryqoTheme.Spacing.md)
            .frame(maxWidth: .infinity, minHeight: 50)
            .background(isRaised ? EntryPalette.leaf : EntryPalette.stone, in: shape)
            .overlay {
                if !isRaised { shape.strokeBorder(EntryPalette.stoneEdge) }
            }
            .offset(y: sinks ? Self.depth : 0)
            .background {
                if isRaised { shape.fill(EntryPalette.leafEdge).offset(y: Self.depth) }
            }
            .padding(.bottom, isRaised ? Self.depth : 0)
            .scaleEffect(!isRaised && configuration.isPressed ? 0.97 : 1)
            .opacity(isEnabled ? 1 : 0.6)
            .contentShape(shape)
            .animation(.spring(response: 0.15, dampingFraction: 0.8), value: configuration.isPressed)
    }
}

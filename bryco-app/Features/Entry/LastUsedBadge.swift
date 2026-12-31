import SwiftUI

struct LastUsedBadge: View {
    var body: some View {
        Text("Último usado")
            .font(.system(.caption, design: .rounded).bold())
            .foregroundStyle(EntryPalette.leaf)
            .padding(.horizontal, 9)
            .padding(.vertical, 2)
            .background(EntryPalette.stone, in: .capsule)
            .overlay { Capsule().strokeBorder(EntryPalette.leaf.opacity(0.6)) }
    }
}

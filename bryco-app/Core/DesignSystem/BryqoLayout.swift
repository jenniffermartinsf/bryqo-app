import SwiftUI

/// The theme's background behind a column of readable width.
struct BryqoScreen<Content: View>: View {
    @ViewBuilder let content: Content

    var body: some View {
        ZStack {
            BryqoTheme.background.ignoresSafeArea()
            content.bryqoReadableWidth()
        }
    }
}

extension View {
    /// Centers the content in a column no wider than `Layout.readableWidth`.
    func bryqoReadableWidth() -> some View {
        frame(maxWidth: BryqoTheme.Layout.readableWidth)
            .frame(maxWidth: .infinity)
    }
}

/// Side by side at the usual text sizes; stacked from `stacksFrom` up, where two columns leave
/// each one a word per line. The accessibility sizes by default; content that breaks earlier
/// (three cards across, a ring beside a label) passes `.xxxLarge`.
struct BryqoAdaptiveStack<Content: View>: View {
    var horizontalAlignment: HorizontalAlignment = .leading
    var verticalAlignment: VerticalAlignment = .center
    var spacing: CGFloat?
    var stacksFrom: DynamicTypeSize = .accessibility1
    @ViewBuilder var content: Content

    @Environment(\.dynamicTypeSize) private var dynamicTypeSize

    var body: some View {
        let layout = dynamicTypeSize >= stacksFrom
            ? AnyLayout(VStackLayout(alignment: horizontalAlignment, spacing: spacing))
            : AnyLayout(HStackLayout(alignment: verticalAlignment, spacing: spacing))
        layout { content }
    }
}

struct BryqoSectionTitle: View {
    let title: String

    var body: some View {
        Text(title)
            .font(.title3.bold())
            .foregroundStyle(BryqoTheme.textPrimary)
            .frame(maxWidth: .infinity, alignment: .leading)
            .accessibilityAddTraits(.isHeader)
    }
}

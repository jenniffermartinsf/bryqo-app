import SwiftUI

// The open screens have no boxes: big type first, and a thin line between one subject and the next.

struct BryqoDivider: View {
    var body: some View {
        BryqoTheme.border
            .frame(height: 1)
            .accessibilityHidden(true)
    }
}

struct BryqoScreenTitle: View {
    let title: String

    var body: some View {
        Text(title)
            .bryqoFont(34, relativeTo: .largeTitle, weight: .heavy)
            .foregroundStyle(BryqoTheme.textPrimary)
            .accessibilityAddTraits(.isHeader)
    }
}

/// The name of a lesson or a unit. At the accessibility sizes it starts smaller, so the longest word
/// ("Monitoramento") still fits the line without breaking.
struct BryqoTopicTitle: View {
    let title: String
    var size: CGFloat = 32

    @Environment(\.dynamicTypeSize) private var dynamicTypeSize

    var body: some View {
        Text(title)
            .bryqoFont(
                dynamicTypeSize.isAccessibilitySize ? min(size, 26) : size, relativeTo: .largeTitle, weight: .heavy
            )
            .foregroundStyle(BryqoTheme.textPrimary)
            .multilineTextAlignment(.leading)
            .fixedSize(horizontal: false, vertical: true)
            .accessibilityAddTraits(.isHeader)
            .accessibilityIdentifier("topic-title")
    }
}

/// A line of a list: what it is on the left and, on the right, its value or control.
struct BryqoRow<Trailing: View>: View {
    let title: String
    var detail: String?
    var tint: Color = BryqoTheme.textPrimary
    @ViewBuilder let trailing: Trailing

    var body: some View {
        BryqoAdaptiveStack(spacing: BryqoTheme.Spacing.md) {
            VStack(alignment: .leading, spacing: 2) {
                Text(title)
                    .font(.headline)
                    .foregroundStyle(tint)
                if let detail {
                    Text(detail)
                        .font(.subheadline)
                        .foregroundStyle(BryqoTheme.textSecondary)
                }
            }
            .multilineTextAlignment(.leading)
            .fixedSize(horizontal: false, vertical: true)
            .frame(maxWidth: .infinity, alignment: .leading)
            trailing
        }
        .padding(.vertical, 14)
        .frame(minHeight: 44)
        .contentShape(.rect)
    }
}

struct BryqoMetric: Identifiable {
    let text: String
    let label: String
    let tint: Color

    var id: String { label }

    init(value: Int, label: String, tint: Color) {
        self.init(text: value.formatted(), label: label, tint: tint)
    }

    init(text: String, label: String, tint: Color) {
        self.text = text
        self.label = label
        self.tint = tint
    }
}

/// Numbers side by side with a line between them; one per row when the text is large.
struct BryqoMetricStrip: View {
    let metrics: [BryqoMetric]

    @Environment(\.dynamicTypeSize) private var dynamicTypeSize

    var body: some View {
        if dynamicTypeSize >= .xxxLarge {
            VStack(alignment: .leading, spacing: BryqoTheme.Spacing.md) {
                ForEach(metrics) { cell($0, alignment: .leading) }
            }
            .frame(maxWidth: .infinity, alignment: .leading)
        } else {
            HStack(spacing: 0) {
                ForEach(metrics) { metric in
                    if metric.id != metrics.first?.id { BryqoTheme.border.frame(width: 1) }
                    cell(metric, alignment: .center).frame(maxWidth: .infinity)
                }
            }
            .fixedSize(horizontal: false, vertical: true)
        }
    }

    private func cell(_ metric: BryqoMetric, alignment: HorizontalAlignment) -> some View {
        VStack(alignment: alignment, spacing: 2) {
            Text(metric.text)
                .bryqoFont(30, relativeTo: .title, weight: .heavy)
                .monospacedDigit()
                .foregroundStyle(metric.tint)
                .contentTransition(.numericText())
            Text(metric.label)
                .font(.footnote.weight(.semibold))
                .foregroundStyle(BryqoTheme.textSecondary)
        }
        .padding(.vertical, BryqoTheme.Spacing.xs)
        .accessibilityElement(children: .combine)
    }
}

#Preview {
    VStack {
        BryqoScreenTitle(title: "Perfil")
        BryqoDivider()
        BryqoMetricStrip(metrics: [
            BryqoMetric(value: 1, label: "dia", tint: BryqoTheme.coral),
            BryqoMetric(value: 30, label: "XP", tint: BryqoTheme.sun),
            BryqoMetric(value: 2, label: "lições", tint: BryqoTheme.success),
        ])
        BryqoDivider()
        BryqoRow(title: "Nome", detail: "Jenni") { Image(systemName: "pencil") }
    }
    .padding()
    .background(BryqoTheme.background)
}

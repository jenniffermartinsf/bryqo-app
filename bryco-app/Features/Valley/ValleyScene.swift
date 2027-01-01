import SwiftUI

/// The top of the valley: the scene, who is studying and, on the river's bank, how far the work is.
struct ValleyScene<Header: View>: View {
    let project: ValleyProject
    let height: CGFloat
    /// The picture is beside the page, so only the texts go here.
    let isBeside: Bool
    /// The status bar, which the scene runs under.
    let topInset: CGFloat
    @ViewBuilder let header: Header

    @Environment(\.dynamicTypeSize) private var dynamicTypeSize

    /// Text this large would cover the scene, so it goes below it.
    private var showsTextBelow: Bool { isBeside || dynamicTypeSize >= .xxxLarge }

    var body: some View {
        VStack(spacing: BryqoTheme.Spacing.lg) {
            if !isBeside { picture }
            if showsTextBelow {
                column(header)
                    .padding(.top, isBeside ? topInset + BryqoTheme.Spacing.sm : 0)
                column(work)
            }
        }
    }

    private var picture: some View {
        ValleyPanorama(project: project)
            .frame(height: height)
            .accessibilityElement(children: .ignore)
            .accessibilityAddTraits(.isImage)
            .accessibilityLabel(
                "Cena do vale: \(project.name), \(project.completedLessons) de \(project.totalLessons) peças construídas"
            )
            .overlay(alignment: .top) {
                if !showsTextBelow { column(header).padding(.top, topInset + BryqoTheme.Spacing.xs) }
            }
            .overlay(alignment: .bottom) {
                if !showsTextBelow { column(work) }
            }
    }

    private func column(_ content: some View) -> some View {
        content
            .padding(.horizontal, BryqoTheme.Spacing.xl)
            .bryqoReadableWidth()
    }

    private var work: some View {
        VStack(alignment: .leading, spacing: BryqoTheme.Spacing.sm) {
            Label {
                Text(project.name).foregroundStyle(BryqoTheme.textPrimary)
            } icon: {
                Image(systemName: "water.waves").foregroundStyle(BryqoTheme.river)
            }
            .font(.headline)

            BryqoAdaptiveStack(spacing: BryqoTheme.Spacing.md) {
                HStack(spacing: BryqoTheme.Spacing.xs) {
                    ForEach(0..<project.totalLessons, id: \.self) { index in
                        Capsule()
                            .fill(index < project.completedLessons ? BryqoTheme.primary : BryqoTheme.track)
                            .frame(maxWidth: 30)
                            .frame(height: 5)
                    }
                }
                Text(verbatim: "\(project.percent)%")
                    .font(.footnote.weight(.semibold).monospacedDigit())
                    .foregroundStyle(BryqoTheme.textPrimary)
                    .frame(maxWidth: .infinity, alignment: .leading)
                Text(project.nextLesson == nil ? "Concluída" : "Construindo")
                    .font(.footnote.weight(.semibold))
                    .foregroundStyle(BryqoTheme.primary)
                    .padding(.horizontal, 10)
                    .padding(.vertical, 3)
                    .background(BryqoTheme.background.opacity(0.7), in: .capsule)
                    .overlay { Capsule().strokeBorder(BryqoTheme.primary.opacity(0.6)) }
                    .fixedSize()
            }
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .accessibilityElement(children: .combine)
    }
}

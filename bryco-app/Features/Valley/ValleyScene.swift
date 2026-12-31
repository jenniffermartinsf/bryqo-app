import SwiftUI

/// The work's diorama and, over it, how far along it is and what Brix is doing.
struct ValleyScene: View {
    let project: ValleyProject

    private static let overlay = Color(hex: 0x141916, alpha: 0.92)

    @Environment(\.dynamicTypeSize) private var dynamicTypeSize

    /// Text this large would cover the scene, so it goes below it.
    private var showsTextBelow: Bool { dynamicTypeSize >= .xxxLarge }

    var body: some View {
        if showsTextBelow {
            VStack(alignment: .leading, spacing: BryqoTheme.Spacing.md) {
                scene
                projectCard
                brixStatus
            }
            .frame(maxWidth: .infinity, alignment: .leading)
        } else {
            scene
                .overlay(alignment: .topLeading) { projectCard.padding(BryqoTheme.Spacing.lg) }
                .overlay(alignment: .bottomLeading) { brixStatus.padding(BryqoTheme.Spacing.lg) }
        }
    }

    private var scene: some View {
        let shape = RoundedRectangle(cornerRadius: BryqoTheme.Radius.card)
        return ValleyDiorama(project: project)
            .aspectRatio(350 / 256, contentMode: .fit)
            .clipShape(shape)
            .overlay { shape.strokeBorder(BryqoTheme.border) }
            .accessibilityElement(children: .ignore)
            .accessibilityAddTraits(.isImage)
            .accessibilityLabel(
                "Cena do vale: \(project.name), \(project.completedLessons) de \(project.totalLessons) peças construídas"
            )
    }

    private var projectCard: some View {
        VStack(alignment: .leading, spacing: BryqoTheme.Spacing.sm) {
            Label {
                Text(project.name).foregroundStyle(BryqoTheme.textPrimary)
            } icon: {
                Image(systemName: "water.waves").foregroundStyle(BryqoTheme.river)
            }
            .font(.subheadline.weight(.semibold))

            HStack(spacing: 10) {
                HStack(spacing: BryqoTheme.Spacing.xs) {
                    ForEach(0..<project.totalLessons, id: \.self) { index in
                        Capsule()
                            .fill(index < project.completedLessons ? BryqoTheme.river : BryqoTheme.track)
                            .frame(width: 30, height: 5)
                    }
                }
                Text(project.progress, format: .percent.precision(.fractionLength(0)))
                    .font(.footnote.weight(.semibold).monospacedDigit())
                    .foregroundStyle(BryqoTheme.textPrimary)
            }
        }
        .padding(.horizontal, BryqoTheme.Spacing.md)
        .padding(.vertical, 10)
        .background(Self.overlay, in: .rect(cornerRadius: 14))
        .overlay { RoundedRectangle(cornerRadius: 14).strokeBorder(BryqoTheme.border) }
    }

    private var brixStatus: some View {
        HStack(spacing: 6) {
            BrixAvatar(size: 24)
            Text(project.nextLesson == nil ? "Brix terminou o vale" : "Brix está construindo")
                .font(.footnote.weight(.semibold))
                .foregroundStyle(BryqoTheme.textPrimary)
        }
        .padding(.leading, 6)
        .padding(.trailing, 14)
        .padding(.vertical, BryqoTheme.Spacing.xs)
        .background(Self.overlay, in: .capsule)
        .overlay { Capsule().strokeBorder(BryqoTheme.border) }
    }
}

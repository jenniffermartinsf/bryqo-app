import BryqoDomain
import SwiftUI

/// An open unit. The active one has a golden border; a finished one folds its lessons with `onToggle`.
struct UnitCard: View {
    let unit: TrailUnit
    var isExpanded = true
    var onToggle: (() -> Void)?

    var body: some View {
        if let onToggle {
            Button(action: onToggle) { card }
                .buttonStyle(PressScaleButtonStyle())
                .accessibilityHint(isExpanded ? "Esconder lições" : "Mostrar lições")
        } else {
            card.accessibilityElement(children: .combine)
        }
    }

    private var card: some View {
        VStack(alignment: .leading, spacing: BryqoTheme.Spacing.lg) {
            HStack(alignment: .firstTextBaseline) {
                VStack(alignment: .leading, spacing: BryqoTheme.Spacing.xs) {
                    Text(unit.unit.title)
                        .font(.title2.bold())
                        .foregroundStyle(BryqoTheme.textPrimary)
                        .accessibilityAddTraits(.isHeader)
                    Text(unit.unit.subtitle)
                        .font(.subheadline)
                        .foregroundStyle(BryqoTheme.textSecondary)
                }
                .multilineTextAlignment(.leading)
                .frame(maxWidth: .infinity, alignment: .leading)
                if onToggle != nil {
                    Image(systemName: "chevron.down")
                        .font(.subheadline.weight(.semibold))
                        .foregroundStyle(BryqoTheme.textSecondary)
                        .rotationEffect(.degrees(isExpanded ? 180 : 0))
                        .accessibilityHidden(true)
                }
            }
            VStack(spacing: BryqoTheme.Spacing.sm) {
                BryqoProgressBar(progress: unit.progress, accessibilityLabel: "Progresso da unidade")
                    .accessibilityHidden(true)
                HStack {
                    Text("Unidade \(unit.number)")
                    Spacer()
                    Text("\(unit.completedLessons) de \(unit.unit.lessons.count) lições")
                }
                .font(.footnote.weight(.semibold))
                .foregroundStyle(BryqoTheme.textSecondary)
            }
        }
        .bryqoCard(
            padding: BryqoTheme.Spacing.xl,
            border: unit.status == .active ? Color(hex: 0x735D2A) : BryqoTheme.border
        )
    }
}

struct LockedUnitCard: View {
    let unit: TrailUnit

    var body: some View {
        BryqoAdaptiveStack(spacing: BryqoTheme.Spacing.lg) {
            Image(systemName: "lock.fill")
                .font(.title3)
                .foregroundStyle(BryqoTheme.stone)
                .frame(width: 48, height: 48)
                .background(Color(hex: 0x222623), in: .rect(cornerRadius: 12))
                // The box doesn't grow with the text, so its icon doesn't either.
                .dynamicTypeSize(...DynamicTypeSize.xLarge)
            VStack(alignment: .leading, spacing: BryqoTheme.Spacing.xs) {
                Text(unit.unit.title)
                    .font(.title3.weight(.semibold))
                    .foregroundStyle(Color(hex: 0xB4BBB4))
                Text("Conclua a unidade anterior para desbloquear")
                    .font(.subheadline)
                    .foregroundStyle(BryqoTheme.textSecondary)
            }
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .bryqoCard(fill: Color(hex: 0x1A1E1B))
        .accessibilityElement(children: .ignore)
        .accessibilityLabel("\(unit.unit.title), bloqueada. Conclua a unidade anterior para desbloquear.")
    }
}

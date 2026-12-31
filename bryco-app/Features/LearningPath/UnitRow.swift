import BryqoDomain
import SwiftUI

/// A unit that isn't on the river: a locked one says what opens it, the others go there with a tap.
struct UnitRow: View {
    let unit: TrailUnit
    /// The unit that has to be finished before this one.
    let previousTitle: String?
    let onOpen: () -> Void

    var body: some View {
        if unit.status == .locked {
            content
                .accessibilityElement(children: .ignore)
                .accessibilityLabel("\(unit.unit.title), bloqueada. \(detail).")
        } else {
            Button(action: onOpen) { content }
                .buttonStyle(PressScaleButtonStyle())
                .accessibilityElement(children: .combine)
                .accessibilityHint("Mostrar as lições no rio")
        }
    }

    private var content: some View {
        HStack(spacing: BryqoTheme.Spacing.lg) {
            Image(systemName: icon)
                .font(.headline)
                .foregroundStyle(iconTint)
                .frame(minWidth: 24)
                .accessibilityHidden(true)
            BryqoRow(
                title: unit.unit.title, detail: detail,
                tint: unit.status == .locked ? Color(hex: 0xB4BBB4) : BryqoTheme.textPrimary
            ) {
                if unit.status != .locked {
                    Text("\(unit.completedLessons) / \(unit.unit.lessons.count)")
                        .font(.footnote.monospacedDigit().bold())
                        .foregroundStyle(iconTint)
                        .fixedSize()
                }
            }
        }
        .contentShape(.rect)
    }

    private var detail: String {
        switch unit.status {
        case .completed: "Unidade concluída"
        case .active: "Em andamento"
        case .locked: "Conclua \(previousTitle ?? "a unidade anterior") para desbloquear"
        }
    }

    private var icon: String {
        switch unit.status {
        case .completed: "checkmark.circle.fill"
        case .active: "play.circle.fill"
        case .locked: "lock.fill"
        }
    }

    private var iconTint: Color {
        switch unit.status {
        case .completed: BryqoTheme.success
        case .active: BryqoTheme.sun
        case .locked: BryqoTheme.stone
        }
    }
}

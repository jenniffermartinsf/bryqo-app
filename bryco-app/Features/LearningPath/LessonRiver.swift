import BryqoDomain
import SwiftUI

/// A unit's lessons side by side on the river. Another tapped, Brix hops over to it.
struct LessonRiver: View {
    let unit: TrailUnit
    let selectedIndex: Int
    /// Just opened, but still drawn locked until the trail reveals it.
    let unrevealedLessonId: String?
    let onSelect: (Int) -> Void

    /// A phone on its side leaves less room above the lesson.
    @Environment(\.verticalSizeClass) private var verticalSizeClass

    private var statuses: [LessonStatus] {
        zip(unit.unit.lessons, unit.lessonStatuses).map { $0.id == unrevealedLessonId ? .locked : $1 }
    }

    var body: some View {
        let statuses = statuses
        RiverScene(
            statuses: statuses, selectedIndex: selectedIndex,
            mood: statuses[selectedIndex] == .locked ? .thinking : .happy
        ) { index, stop in
            let isSelected = index == selectedIndex
            Button { onSelect(index) } label: {
                stop
                    .frame(minWidth: 56, minHeight: 56)
                    .contentShape(.circle)
            }
            .buttonStyle(PressScaleButtonStyle())
            .accessibilityLabel(unit.unit.lessons[index].title)
            .accessibilityValue("Lição \(index + 1), \(statuses[index].name)")
            .accessibilityAddTraits(isSelected ? .isSelected : [])
        }
        .frame(height: verticalSizeClass == .compact ? 152 : 236)
        .sensoryFeedback(.impact(weight: .light), trigger: selectedIndex)
    }
}

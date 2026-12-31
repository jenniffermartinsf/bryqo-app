import BryqoDomain
import SwiftUI

/// A unit's lessons in a zigzag, joined by a road. The ones done show the XP earned, the current one
/// has a golden ring and "Começar agora", and the locked ones are dim.
struct LessonPathView: View {
    let unit: TrailUnit
    /// Just opened, but still drawn locked until the trail reveals it.
    let unrevealedLessonId: String?
    let cards: Namespace.ID
    let onOpen: (Lesson) -> Void
    let onLockedTap: () -> Void

    @Environment(\.dynamicTypeSize) private var dynamicTypeSize

    private func status(_ index: Int) -> LessonStatus {
        unit.unit.lessons[index].id == unrevealedLessonId ? .locked : unit.lessonStatuses[index]
    }

    var body: some View {
        // At the accessibility sizes the path is a straight column, so each name gets the full width.
        ZigZagLayout(isStraight: dynamicTypeSize.isAccessibilitySize) {
            ForEach(Array(unit.unit.lessons.enumerated()), id: \.element.id) { index, lesson in
                LessonStop(index: index, lesson: lesson, status: status(index), cards: cards) {
                    if status(index) == .locked { onLockedTap() } else { onOpen(lesson) }
                }
                .id(lesson.id)
            }
        }
        .frame(maxWidth: .infinity)
        .backgroundPreferenceValue(NodeCenters.self) { centers in
            GeometryReader { geometry in
                ForEach(1..<max(unit.unit.lessons.count, 1), id: \.self) { index in
                    if let from = centers[index - 1], let to = centers[index] {
                        let road = Road(from: geometry[from], to: geometry[to])
                        let style = StrokeStyle(lineWidth: 10, lineCap: .round)
                        road.stroke(Color(hex: 0x2A302B), style: style)
                        // A shape of its own, so the road grows toward a lesson as it opens.
                        let isReached = status(index) != .locked
                        road.trim(from: 0, to: isReached ? 1 : 0)
                            .stroke(Color(hex: 0x31557D), style: style)
                            .opacity(isReached ? 1 : 0)
                    }
                }
            }
            .accessibilityHidden(true)
        }
    }
}

private struct NodeCenters: PreferenceKey {
    static let defaultValue: [Int: Anchor<CGPoint>] = [:]

    static func reduce(value: inout [Int: Anchor<CGPoint>], nextValue: () -> [Int: Anchor<CGPoint>]) {
        value.merge(nextValue()) { $1 }
    }
}

private nonisolated struct Road: Shape {
    let from: CGPoint
    let to: CGPoint

    func path(in rect: CGRect) -> Path {
        let middle = (from.y + to.y) / 2
        var path = Path()
        path.move(to: from)
        path.addCurve(to: to, control1: CGPoint(x: from.x, y: middle), control2: CGPoint(x: to.x, y: middle))
        return path
    }
}

/// One stop below the other: left, centre, right, centre.
private nonisolated struct ZigZagLayout: Layout {
    let isStraight: Bool

    private static let places: [CGFloat] = [0.24, 0.5, 0.76, 0.5]
    private static let gap: CGFloat = 20

    private func sizes(_ width: CGFloat, _ subviews: Subviews) -> [CGSize] {
        subviews.map { $0.sizeThatFits(ProposedViewSize(width: isStraight ? width : width * 0.62, height: nil)) }
    }

    func sizeThatFits(proposal: ProposedViewSize, subviews: Subviews, cache: inout ()) -> CGSize {
        let width = proposal.replacingUnspecifiedDimensions().width
        let heights = sizes(width, subviews).map(\.height)
        return CGSize(width: width, height: heights.reduce(0, +) + Self.gap * CGFloat(max(heights.count - 1, 0)))
    }

    func placeSubviews(in bounds: CGRect, proposal: ProposedViewSize, subviews: Subviews, cache: inout ()) {
        var y = bounds.minY
        for (index, size) in sizes(bounds.width, subviews).enumerated() {
            let place = isStraight ? 0.5 : Self.places[index % Self.places.count]
            let x = min(max(place * bounds.width - size.width / 2, 0), max(bounds.width - size.width, 0))
            subviews[index].place(at: CGPoint(x: bounds.minX + x, y: y), proposal: ProposedViewSize(size))
            y += size.height + Self.gap
        }
    }
}

// MARK: - Stop

private struct LessonStop: View {
    let index: Int
    let lesson: Lesson
    let status: LessonStatus
    let cards: Namespace.ID
    let onTap: () -> Void

    private var isCurrent: Bool { status == .available }

    var body: some View {
        Button(action: onTap) {
            label.contentShape(.rect)
        }
        .buttonStyle(PressScaleButtonStyle())
        .sensoryFeedback(trigger: status) { old, new in
            old == .locked && new == .available ? .impact(weight: .medium) : nil
        }
        .accessibilityElement(children: .ignore)
        .accessibilityAddTraits(.isButton)
        .accessibilityLabel(lesson.title)
        .accessibilityValue(statusDescription)
        .accessibilityAction { onTap() }
    }

    private var label: some View {
        VStack(spacing: BryqoTheme.Spacing.sm) {
            LessonNode(status: status)
                .matchedTransitionSource(id: lesson.id, in: cards)
                .anchorPreference(key: NodeCenters.self, value: .center) { [index: $0] }
                .overlay(alignment: .top) {
                    if status == .completed { xpBadge.offset(x: 30, y: -10) }
                }
            VStack(spacing: BryqoTheme.Spacing.xs) {
                Text(lesson.title)
                    .font(isCurrent ? .headline : .subheadline.weight(.semibold))
                    .foregroundStyle(status == .locked ? BryqoTheme.textSecondary : BryqoTheme.textPrimary)
                if isCurrent {
                    Text("Começar agora")
                        .font(.footnote.weight(.semibold))
                        .foregroundStyle(BryqoTheme.sun)
                }
            }
            .multilineTextAlignment(.center)
        }
    }

    private var statusDescription: String {
        switch status {
        case .completed: "Concluída, \(lesson.xpReward) XP ganhos"
        case .available: "Disponível"
        case .locked: "Bloqueada"
        }
    }

    private var xpBadge: some View {
        Text("+\(lesson.xpReward) XP")
            .font(.caption.weight(.semibold).monospacedDigit())
            .foregroundStyle(BryqoTheme.sun)
            .padding(.horizontal, BryqoTheme.Spacing.sm)
            .padding(.vertical, 3)
            .background(BryqoTheme.track, in: .capsule)
            .overlay { Capsule().strokeBorder(Color(hex: 0x5C4C27)) }
            .fixedSize()
    }
}

/// A raised disc, like the buttons: the solid edge below gives it depth. Lessons done are water, and
/// green is left for the one to start now.
private struct LessonNode: View {
    let status: LessonStatus

    private static let depth: CGFloat = 5

    private var size: CGFloat { status == .available ? 80 : 64 }

    var body: some View {
        Circle()
            .fill(face)
            .frame(width: size, height: size)
            .overlay {
                Image(systemName: icon)
                    .font(.system(size: status == .available ? 32 : 24, weight: .bold))
                    .contentTransition(.symbolEffect(.replace))
                    .foregroundStyle(ink)
            }
            .offset(y: -Self.depth / 2)
            .background { Circle().fill(edge).offset(y: Self.depth / 2) }
            .padding(status == .available ? 8 : 0)
            .overlay {
                if status == .available {
                    Circle().strokeBorder(Color(hex: 0x9E7C30), lineWidth: 2)
                }
            }
    }

    private var icon: String {
        switch status {
        case .completed: "checkmark"
        case .available: "star.fill"
        case .locked: "lock.fill"
        }
    }

    private var face: Color {
        switch status {
        case .completed: BryqoTheme.river
        case .available: BryqoTheme.primary
        case .locked: BryqoTheme.elevatedSurface
        }
    }

    private var edge: Color {
        switch status {
        case .completed: Color(hex: 0x1F4E85)
        case .available: BryqoTheme.primaryShadow
        case .locked: Color(hex: 0x1A1E1B)
        }
    }

    private var ink: Color {
        switch status {
        case .completed: Color(hex: 0x06203F)
        case .available: BryqoTheme.onPrimary
        case .locked: BryqoTheme.stone
        }
    }
}

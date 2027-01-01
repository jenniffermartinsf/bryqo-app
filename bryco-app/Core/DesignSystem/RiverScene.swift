import SwiftUI

/// The river at night with a stop for each lesson, or each step of one, and Brix standing on the
/// current stop. When it changes, he hops there.
struct RiverScene<Stop: View>: View {
    let statuses: [LessonStatus]
    let selectedIndex: Int
    let mood: BrixMood
    /// Each change makes Brix jump for joy where he is.
    var cheers = 0
    /// Wraps the drawing of a stop, to make it a button for instance.
    @ViewBuilder let stop: (Int, RiverStopDisc) -> Stop

    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    /// How far the water is lit: up to the last stop already open.
    private var reachedIndex: Int { statuses.lastIndex { $0 != .locked } ?? 0 }

    var body: some View {
        GeometryReader { proxy in
            let insets = proxy.safeAreaInsets
            let river = RiverShape(
                size: proxy.size, stops: statuses.count, overhang: max(insets.leading, insets.trailing) + 12
            )
            ZStack(alignment: .topLeading) {
                // On its side a phone has insets left and right: only the stops keep out of them.
                NightHills()
                    .padding(.leading, -insets.leading)
                    .padding(.trailing, -insets.trailing)
                water(river, width: proxy.size.width)
                ForEach(statuses.indices, id: \.self) { index in
                    stop(index, RiverStopDisc(
                        number: index + 1, status: statuses[index], isSelected: index == selectedIndex
                    ))
                    .position(river.stop(CGFloat(index)))
                }
                LivingBrix(mood: mood, size: BrixHop.size, hop: selectedIndex, cheers: cheers)
                    .modifier(BrixHop(river: river, place: CGFloat(selectedIndex)))
                    .allowsHitTesting(false)
                    .accessibilityHidden(true)
            }
            .animation(reduceMotion ? nil : .easeInOut(duration: 0.5), value: selectedIndex)
            .animation(reduceMotion ? nil : .easeInOut(duration: 0.6), value: reachedIndex)
        }
    }

    private func water(_ river: RiverShape, width: CGFloat) -> some View {
        let style = StrokeStyle(lineWidth: 9, lineCap: .round, lineJoin: .round)
        return ZStack(alignment: .topLeading) {
            river.stroke(Color(hex: 0x24384C), style: style)
            river.stroke(Color(hex: 0x3B7CC0), style: style)
                .mask(alignment: .leading) {
                    Rectangle()
                        .frame(width: river.overhang + (reachedIndex == statuses.count - 1
                            ? width + river.overhang : river.stop(CGFloat(reachedIndex)).x))
                        .offset(x: -river.overhang)
                }
        }
        .accessibilityHidden(true)
    }
}

/// A gentle curve from one edge to the other, with the stops evenly spread along it.
nonisolated struct RiverShape: Shape {
    let size: CGSize
    let stops: Int
    /// How far the water goes past each edge.
    var overhang: CGFloat = 12

    /// Further apart than this, the stops would stop reading as a path.
    private static let widestGap: CGFloat = 130
    private static let margin: CGFloat = 48

    /// Where a stop is; between two whole numbers, the water between them.
    func stop(_ place: CGFloat) -> CGPoint {
        let gaps = CGFloat(max(stops - 1, 1))
        let gap = min((size.width - Self.margin * 2) / gaps, Self.widestGap)
        let x = size.width / 2 + (place - CGFloat(stops - 1) / 2) * gap
        return CGPoint(x: x, y: surface(at: x))
    }

    private func surface(at x: CGFloat) -> CGFloat {
        guard size.width > 0 else { return size.height * 0.7 }
        return size.height * 0.7 + sin((x / size.width) * 2 * .pi - 0.4) * 13
    }

    func path(in rect: CGRect) -> Path {
        var path = Path()
        for x in stride(from: -overhang, through: size.width + overhang, by: 6) {
            let point = CGPoint(x: x, y: surface(at: x))
            if path.isEmpty { path.move(to: point) } else { path.addLine(to: point) }
        }
        return path
    }
}

/// Keeps Brix on a stop and, while the place changes, lifts him in an arc for each one he passes.
private struct BrixHop: ViewModifier, Animatable {
    static let size: CGFloat = 78
    private static let arc: CGFloat = 26

    let river: RiverShape
    var place: CGFloat

    var animatableData: CGFloat {
        get { place }
        set { place = newValue }
    }

    func body(content: Content) -> some View {
        let ground = river.stop(place)
        let lift = abs(sin(place * .pi)) * Self.arc
        // His feet touch the top of the disc.
        content.position(x: ground.x, y: ground.y - RiverStopDisc.selectedSize / 2 - Self.size / 2 + 5 - lift)
    }
}

/// A stop's disc: green for the current one, a green ring for the ones done, dim while locked.
struct RiverStopDisc: View {
    static let selectedSize: CGFloat = 62
    static let size: CGFloat = 48
    private static let depth: CGFloat = 5

    let number: Int
    let status: LessonStatus
    let isSelected: Bool

    private var diameter: CGFloat { isSelected ? Self.selectedSize : Self.size }

    var body: some View {
        Circle()
            .fill(face)
            .strokeBorder(ring, lineWidth: isSelected ? 4 : 2.5)
            .frame(width: diameter, height: diameter)
            .overlay {
                Group {
                    if status == .completed {
                        // The disc doesn't grow with the text, so its symbol doesn't either.
                        Image(systemName: "checkmark").font(.system(size: isSelected ? 24 : 17, weight: .heavy))
                    } else {
                        Text(verbatim: "\(number)")
                    }
                }
                // Even at the largest text size a digit still fits the disc.
                .font((isSelected ? Font.title2 : .headline).weight(.heavy))
                .fixedSize()
                .foregroundStyle(ink)
            }
            .background { Circle().fill(edge).offset(y: Self.depth) }
    }

    private var isOpen: Bool { status != .locked }

    private var face: Color {
        if isSelected { return isOpen ? BryqoTheme.primary : BryqoTheme.elevatedSurface }
        return status == .completed ? Color(hex: 0x17251C) : BryqoTheme.elevatedSurface
    }

    private var ring: Color {
        switch status {
        case .completed: isSelected ? Color(hex: 0xC4F0CE) : BryqoTheme.primary
        case .available: isSelected ? Color(hex: 0xC4F0CE) : BryqoTheme.sun
        case .locked: isSelected ? BryqoTheme.stone : Color(hex: 0x3A413B)
        }
    }

    private var edge: Color { isSelected && isOpen ? BryqoTheme.primaryShadow : Color(hex: 0x0B0E0C) }

    private var ink: Color {
        if isSelected && isOpen { return BryqoTheme.onPrimary }
        switch status {
        case .completed: return BryqoTheme.primary
        case .available: return BryqoTheme.sun
        case .locked: return Color(hex: 0xB4BBB4)
        }
    }
}

/// The valley far away: the moon, a few stars and three lines of hills.
private struct NightHills: View {
    var body: some View {
        Canvas { context, size in
            let sky = CGRect(origin: .zero, size: size)
            context.fill(Path(sky), with: .linearGradient(
                Gradient(colors: [BryqoTheme.background, Color(hex: 0x14251D), BryqoTheme.background]),
                startPoint: .zero, endPoint: CGPoint(x: 0, y: size.height)
            ))

            // High enough to clear Brix on the stop below it.
            let moon = CGPoint(x: size.width * 0.84, y: size.height * 0.15)
            context.fill(Circle().path(in: Self.disc(moon, 34)), with: .radialGradient(
                Gradient(colors: [BryqoTheme.sun.opacity(0.32), BryqoTheme.sun.opacity(0)]),
                center: moon, startRadius: 8, endRadius: 34
            ))
            context.fill(Circle().path(in: Self.disc(moon, 13)), with: .color(Color(hex: 0xC99A3E)))

            for (x, y, radius) in [(0.09, 0.3, 1.2), (0.27, 0.2, 1.6), (0.44, 0.3, 1.1), (0.6, 0.17, 1.5), (0.7, 0.36, 1.1)] {
                let star = CGPoint(x: size.width * x, y: size.height * y)
                context.fill(Circle().path(in: Self.disc(star, radius)), with: .color(BryqoTheme.textPrimary.opacity(0.5)))
            }

            hill(&context, size, top: 0.5, sway: 0.09, shift: 0.6, color: Color(hex: 0x172A20))
            hill(&context, size, top: 0.6, sway: 0.07, shift: 2.9, color: Color(hex: 0x142219))
            // The near bank melts into the page.
            hill(&context, size, top: 0.82, sway: 0.04, shift: 4.4, color: BryqoTheme.background)
        }
        .accessibilityHidden(true)
    }

    private static func disc(_ center: CGPoint, _ radius: CGFloat) -> CGRect {
        CGRect(x: center.x - radius, y: center.y - radius, width: radius * 2, height: radius * 2)
    }

    private func hill(
        _ context: inout GraphicsContext, _ size: CGSize, top: CGFloat, sway: CGFloat, shift: CGFloat, color: Color
    ) {
        var path = Path()
        path.move(to: CGPoint(x: 0, y: size.height))
        for x in stride(from: 0, through: size.width + 6, by: 6) {
            path.addLine(to: CGPoint(x: x, y: size.height * (top + sin(x / size.width * 5 + shift) * sway)))
        }
        path.addLine(to: CGPoint(x: size.width + 6, y: size.height))
        path.closeSubpath()
        context.fill(path, with: .color(color))
    }
}

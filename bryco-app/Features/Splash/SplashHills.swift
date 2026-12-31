import SwiftUI

/// The prototype's hills, river and sun, drawn on a 390 × 220 grid and stretched to the width.
/// They rise into place as the splash enters, the ones at the back from further down.
struct SplashHills: View {
    nonisolated static let height: CGFloat = 220
    private static let rise: CGFloat = 24

    let hasEntered: Bool

    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    var body: some View {
        ZStack {
            GeometryReader { proxy in
                Circle()
                    .fill(SplashColors.sun)
                    .frame(width: 68, height: 68)
                    .position(x: proxy.size.width * 308 / HillShape.gridWidth, y: 47)
            }
            .opacity(hasEntered ? 1 : 0)
            .offset(y: offset(1.6))

            HillShape.back.fill(SplashColors.hillBack).offset(y: offset(1))
            HillShape.middle.fill(SplashColors.hillMiddle).offset(y: offset(0.6))
            HillShape.river.fill(SplashColors.river).offset(y: offset(0.3))
            HillShape.ground.fill(BryqoTheme.background)
        }
        .frame(height: Self.height)
        .clipped()
        .accessibilityHidden(true)
    }

    private func offset(_ depth: CGFloat) -> CGFloat {
        hasEntered || reduceMotion ? 0 : Self.rise * depth
    }
}

/// A band whose top is a curve in grid units, and that goes down to the bottom.
private nonisolated struct HillShape: Shape {
    static let gridWidth: CGFloat = 390

    struct Curve {
        let control1: CGPoint
        let control2: CGPoint
        let end: CGPoint

        init(_ x1: CGFloat, _ y1: CGFloat, _ x2: CGFloat, _ y2: CGFloat, _ x3: CGFloat, _ y3: CGFloat) {
            control1 = CGPoint(x: x1, y: y1)
            control2 = CGPoint(x: x2, y: y2)
            end = CGPoint(x: x3, y: y3)
        }
    }

    let start: CGFloat
    let curves: [Curve]

    static let back = HillShape(start: 87, curves: [
        Curve(40, 70, 85, 57, 125, 57), Curve(200, 57, 265, 101, 330, 101), Curve(362, 101, 384, 86, 390, 63),
    ])
    static let middle = HillShape(start: 122, curves: [
        Curve(50, 108, 95, 98, 143, 98), Curve(230, 98, 300, 135, 352, 135), Curve(370, 135, 384, 132, 390, 130),
    ])
    static let river = HillShape(start: 165, curves: [
        Curve(45, 156, 95, 149, 140, 149), Curve(220, 149, 290, 168, 330, 168), Curve(355, 168, 375, 160, 390, 150),
    ])
    static let ground = HillShape(start: 172, curves: [
        Curve(50, 169, 100, 166, 150, 166), Curve(230, 166, 320, 173, 390, 173),
    ])

    func path(in rect: CGRect) -> Path {
        let scale = CGAffineTransform(scaleX: rect.width / Self.gridWidth, y: rect.height / SplashHills.height)
        var path = Path()
        path.move(to: CGPoint(x: 0, y: start))
        for curve in curves {
            path.addCurve(to: curve.end, control1: curve.control1, control2: curve.control2)
        }
        path.addLine(to: CGPoint(x: Self.gridWidth, y: SplashHills.height))
        path.addLine(to: CGPoint(x: 0, y: SplashHills.height))
        path.closeSubpath()
        return path.applying(scale)
    }
}

import SwiftUI

/// One firework of the lesson's party: a streak climbs, opens into sparks and dies out slowly.
/// Places and sizes are fractions of the scene, so it fits any screen.
nonisolated struct Firework {
    enum Figure { case burst, openBrace, closeBrace }

    /// Where a firework is in its life. Each value goes from 0 to 1.
    enum Stage: Equatable {
        case waiting
        case climbing(Double)
        case open(growth: Double, fade: Double)
    }

    /// The whole show, which then starts over.
    static let showLength = 7.0
    static let climb = 0.55
    private static let growth = 0.9
    private static let life = 2.9

    let launch: Double
    let center: UnitPoint
    let radius: CGFloat
    let outer: Color
    let inner: Color
    var figure = Figure.burst

    func stage(at time: Double) -> Stage {
        let age = time - launch
        guard time >= launch else { return .waiting }
        // A firework from the end of a show is still fading when the next one starts.
        let turn = age.truncatingRemainder(dividingBy: Self.showLength)
        if turn < Self.climb { return .climbing(turn / Self.climb) }
        let open = turn - Self.climb
        guard open < Self.life else { return .waiting }
        let growth = 1 - pow(1 - min(open / Self.growth, 1), 3)
        return .open(growth: growth, fade: max(0, (open - Self.growth) / (Self.life - Self.growth)))
    }

    /// Where each spark ends up around the center, for a radius of 1. The inner ones take the second color.
    var sparks: [(end: CGPoint, isInner: Bool)] {
        switch figure {
        case .burst:
            Self.ring(count: 20, radius: 1, turn: 0).map { (end: $0, isInner: false) }
                + Self.ring(count: 12, radius: 0.56, turn: 0.26).map { (end: $0, isInner: true) }
        case .openBrace: Self.brace(facing: 1)
        case .closeBrace: Self.brace(facing: -1)
        }
    }

    private static func ring(count: Int, radius: Double, turn: Double) -> [CGPoint] {
        (0..<count).map { index in
            let angle = Double(index) / Double(count) * 2 * .pi + turn
            return CGPoint(x: cos(angle) * radius, y: sin(angle) * radius)
        }
    }

    /// `{`, or `}` when facing the other way: a tip in the middle and both ends curling in.
    private static func brace(facing side: Double) -> [(end: CGPoint, isInner: Bool)] {
        let half: [(Double, Double)] = [
            (-0.52, 0), (-0.3, 0.07), (-0.13, 0.2), (-0.08, 0.36), (-0.08, 0.53), (-0.06, 0.7), (0.05, 0.86), (0.23, 0.96), (0.44, 1),
        ]
        // One more spark between each two, so the figure reads as a line.
        let between = zip(half, half.dropFirst()).map { (($0.0 + $1.0) / 2, ($0.1 + $1.1) / 2) }
        return (half + between).flatMap { x, y in
            (y == 0 ? [y] : [y, -y]).map { (end: CGPoint(x: x * side, y: $0), isInner: false) }
        }
    }

    /// The show. The braces open first, one on each side of Brix and at his height, whatever it is.
    static let show: [Firework] = [
        Firework(launch: 0.15, center: .init(x: 0.14, y: 0.42), radius: 0.21, outer: BryqoTheme.primary, inner: BryqoTheme.primary, figure: .openBrace),
        Firework(launch: 0.15, center: .init(x: 0.86, y: 0.42), radius: 0.21, outer: BryqoTheme.primary, inner: BryqoTheme.primary, figure: .closeBrace),
        Firework(launch: 1.5, center: .init(x: 0.5, y: 0.22), radius: 0.17, outer: BryqoTheme.sun, inner: BryqoTheme.coral),
        Firework(launch: 2.7, center: .init(x: 0.15, y: 0.3), radius: 0.21, outer: BryqoTheme.river, inner: BryqoTheme.textPrimary),
        Firework(launch: 3.5, center: .init(x: 0.84, y: 0.27), radius: 0.22, outer: BryqoTheme.coral, inner: BryqoTheme.sun),
        Firework(launch: 4.6, center: .init(x: 0.34, y: 0.2), radius: 0.15, outer: BryqoTheme.primary, inner: BryqoTheme.sun),
        Firework(launch: 5.2, center: .init(x: 0.68, y: 0.21), radius: 0.14, outer: BryqoTheme.sun, inner: BryqoTheme.river),
    ]
}

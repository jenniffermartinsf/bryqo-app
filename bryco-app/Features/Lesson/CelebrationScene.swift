import SwiftUI

/// The party for a finished lesson: Brix jumps for joy on the bank while fireworks open over the
/// valley, the first ones as the braces of a block of code around him. With Reduce Motion it is a
/// still picture of that moment.
struct CelebrationScene: View {
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @State private var start = Date.now
    @State private var cheers = 0
    @State private var isVisible = true

    /// The braces fully open.
    private static let stillTime = 1.5
    private static let ground = 0.9

    private static func brixSize(in size: CGSize) -> CGFloat { min(size.width * 0.62, size.height * 0.58) }

    private var isStill: Bool { reduceMotion || ValleyDiorama.isStillForTests }

    var body: some View {
        GeometryReader { proxy in
            let size = proxy.size
            let brix = Self.brixSize(in: size)
            TimelineView(.animation(minimumInterval: 1 / 30, paused: isStill || !isVisible)) { timeline in
                let time = isStill ? Self.stillTime : timeline.date.timeIntervalSince(start)
                Canvas { context, size in
                    NightSky.draw(in: &context, size: size)
                    for firework in Firework.show { draw(firework, at: time, in: &context, size: size) }
                    NightSky.drawBank(in: &context, size: size)
                }
            }
            .overlay {
                LivingBrix(mood: .happy, size: brix, hop: 0, cheers: cheers)
                    .position(x: size.width / 2, y: size.height * Self.ground - brix / 2)
            }
        }
        .onScrollVisibilityChange(threshold: 0.01) { isVisible = $0 }
        .task {
            guard !isStill else { return }
            start = .now
            // He jumps each time the braces open.
            try? await Task.sleep(for: .seconds(0.7))
            while !Task.isCancelled {
                cheers += 1
                try? await Task.sleep(for: .seconds(Firework.showLength))
            }
        }
    }

    private func draw(_ firework: Firework, at time: Double, in context: inout GraphicsContext, size: CGSize) {
        let isBrace = firework.figure != .burst
        let center = CGPoint(
            x: size.width * firework.center.x,
            y: isBrace ? size.height * Self.ground - Self.brixSize(in: size) * 0.78 : size.height * firework.center.y
        )
        let water = size.height * NightSky.horizon
        switch firework.stage(at: time) {
        case .waiting:
            return
        case .climbing(let progress):
            let head = water + (center.y - water) * (1 - pow(1 - progress, 2))
            var streak = Path()
            streak.move(to: CGPoint(x: center.x, y: head))
            streak.addLine(to: CGPoint(x: center.x, y: min(head + 22, water)))
            context.stroke(streak, with: .linearGradient(
                Gradient(colors: [firework.outer, firework.outer.opacity(0)]),
                startPoint: CGPoint(x: center.x, y: head), endPoint: CGPoint(x: center.x, y: head + 22)
            ), style: StrokeStyle(lineWidth: 2.5, lineCap: .round))
        case .open(let growth, let fade):
            let light = 1 - fade
            let radius = min(size.width, size.height) * firework.radius
            glow(firework.outer.opacity(0.3 * light), at: center, radius: radius * 1.3 * growth, in: &context)
            reflect(firework.outer.opacity(0.5 * light * growth), x: center.x, width: radius, in: context, size: size)

            // Sparks shrink toward their tips and sink a little as they die.
            let tail = isBrace ? 0.94 : 0.5 + 0.3 * fade
            for spark in firework.sparks {
                let sink = fade * fade * radius * 0.16
                let tip = CGPoint(x: center.x + spark.end.x * radius * growth, y: center.y + spark.end.y * radius * growth + sink)
                let color = (spark.isInner ? firework.inner : firework.outer).opacity(light)
                let width = max(1.6, radius * (isBrace ? 0.052 : 0.045))
                var line = Path()
                line.move(to: CGPoint(
                    x: center.x + spark.end.x * radius * growth * tail,
                    y: center.y + spark.end.y * radius * growth * tail + sink
                ))
                line.addLine(to: tip)
                context.stroke(line, with: .color(color), style: StrokeStyle(lineWidth: width, lineCap: .round))
                let dot = width * 1.1
                context.fill(Circle().path(in: CGRect(x: tip.x - dot, y: tip.y - dot, width: dot * 2, height: dot * 2)), with: .color(color))
            }
        }
    }

    private func glow(_ color: Color, at center: CGPoint, radius: CGFloat, in context: inout GraphicsContext) {
        context.fill(
            Circle().path(in: CGRect(x: center.x - radius, y: center.y - radius, width: radius * 2, height: radius * 2)),
            with: .radialGradient(Gradient(colors: [color, color.opacity(0)]), center: center, startRadius: 0, endRadius: max(radius, 1))
        )
    }

    /// The river gives each color back, broken by the ripples.
    private func reflect(_ color: Color, x: CGFloat, width: CGFloat, in context: GraphicsContext, size: CGSize) {
        let top = size.height * NightSky.horizon
        let depth = size.height * 0.2
        for row in 0..<7 {
            let place = Double(row) / 7
            let half = width * (0.55 + 0.35 * sin(Double(row) * 2.3))
            let y = top + 5 + depth * place
            context.fill(
                Capsule().path(in: CGRect(x: x - half, y: y, width: half * 2, height: 3)),
                with: .linearGradient(
                    Gradient(colors: [color.opacity(0), color.opacity(1 - place), color.opacity(0)]),
                    startPoint: CGPoint(x: x - half, y: y), endPoint: CGPoint(x: x + half, y: y)
                )
            )
        }
    }
}

/// The valley at night, still: stars, hills with lit cabins, the river and the bank.
private enum NightSky {
    static let horizon = 0.66

    static func draw(in context: inout GraphicsContext, size: CGSize) {
        let water = size.height * horizon
        context.fill(Path(CGRect(origin: .zero, size: size)), with: .linearGradient(
            Gradient(colors: [Color(hex: 0x0A1420), Color(hex: 0x12303A)]), startPoint: .zero, endPoint: CGPoint(x: 0, y: water)
        ))
        for index in 0..<26 {
            let x = Double(index * 37 % 100) / 100 * size.width
            let y = Double(index * 53 % 90) / 100 * water * 0.8
            let radius = index.isMultiple(of: 4) ? 1.4 : 0.8
            context.fill(
                Circle().path(in: CGRect(x: x, y: y, width: radius * 2, height: radius * 2)),
                with: .color(BryqoTheme.textPrimary.opacity(index.isMultiple(of: 3) ? 0.6 : 0.3))
            )
        }
        hill(in: context, size: size, top: 0.54, sway: 0.05, shift: 0.4, color: Color(hex: 0x143028))
        hill(in: context, size: size, top: 0.61, sway: 0.03, shift: 3.1, color: Color(hex: 0x10241D))
        context.fill(
            Path(CGRect(x: 0, y: water, width: size.width, height: size.height - water)),
            with: .linearGradient(
                Gradient(colors: [Color(hex: 0x1D4A66), Color(hex: 0x10283A)]),
                startPoint: CGPoint(x: 0, y: water), endPoint: CGPoint(x: 0, y: size.height * 0.9)
            )
        )
        for x in [0.05, 0.1, 0.13, 0.26, 0.71, 0.77, 0.88, 0.94] {
            let light = CGPoint(x: size.width * x, y: water - 6 - (x * 70).truncatingRemainder(dividingBy: 5))
            context.fill(RoundedRectangle(cornerRadius: 1).path(in: CGRect(x: light.x, y: light.y, width: 3.5, height: 3.5)), with: .color(BryqoTheme.sun))
            context.fill(Capsule().path(in: CGRect(x: light.x + 0.5, y: water + 2, width: 2.5, height: 12)), with: .color(BryqoTheme.sun.opacity(0.22)))
        }
    }

    /// Where Brix stands. It melts into the page below.
    static func drawBank(in context: inout GraphicsContext, size: CGSize) {
        var bank = Path()
        bank.move(to: CGPoint(x: 0, y: size.height))
        for x in stride(from: 0, through: size.width + 6, by: 6) {
            bank.addLine(to: CGPoint(x: x, y: size.height * (0.87 + cos(x / size.width * 2 * .pi) * 0.025)))
        }
        bank.addLine(to: CGPoint(x: size.width + 6, y: size.height))
        bank.closeSubpath()
        context.fill(bank, with: .linearGradient(
            Gradient(colors: [Color(hex: 0x1E3B2A), BryqoTheme.background]),
            startPoint: CGPoint(x: 0, y: size.height * 0.845), endPoint: CGPoint(x: 0, y: size.height * 0.99)
        ))
    }

    private static func hill(in context: GraphicsContext, size: CGSize, top: Double, sway: Double, shift: Double, color: Color) {
        var path = Path()
        path.move(to: CGPoint(x: 0, y: size.height))
        for x in stride(from: 0, through: size.width + 6, by: 6) {
            path.addLine(to: CGPoint(x: x, y: size.height * (top + sin(x / size.width * 6 + shift) * sway)))
        }
        path.addLine(to: CGPoint(x: size.width + 6, y: size.height))
        path.closeSubpath()
        context.fill(path, with: .color(color))
    }
}

#Preview {
    CelebrationScene().frame(height: 380)
}

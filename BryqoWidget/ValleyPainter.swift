import CoreText
import SwiftUI

/// Paints the widget's scene: the sky of the hour, the streak as a monument behind the hills, the
/// river, and Brix rising on the dam. Same proportions and colors as the Android widget.
struct ValleyPainter {
    let moment: ValleyMoment
    /// Deep water kept free under the scene, for the text of the small widget.
    var textBand: CGFloat = 0

    private static let waterLine = 0.64
    private static let damCenter = 0.76

    /// 0 at night, 1 by day: darkens the landscape along with the sky.
    private var light: Double {
        min(1, max(0, (cos(abs(moment.hour - 12.5) / 12 * .pi) + 0.35) / 0.85))
    }

    func paint(_ context: inout GraphicsContext, size: CGSize) {
        let scene = CGSize(width: size.width, height: size.height - textBand)
        sky(context, scene)
        number(context, scene)
        hill(context, scene, size, mix(0x123021, 0x2C7A4B), 0.52, 0.44, 0.46)
        hill(context, scene, size, mix(0x1E4A33, 0x4FA36F), 0.61, 0.55, 0.51)
        brix(context, scene)
        let surface = scene.height * Self.waterLine
        context.fill(wave(at: surface, scene, size), with: .color(mix(0x1F5158, 0x3F8B90)))
        context.fill(
            wave(at: surface + scene.height * 0.045, scene, size), with: .color(mix(0x0B2A30, 0x14494F))
        )
        dam(context, scene)
        if moment.logs == ValleyMoment.logCount { fireflies(context, scene) }
    }

    // MARK: - Sky

    private func sky(_ context: GraphicsContext, _ size: CGSize) {
        let colors = Self.sky(at: moment.hour)
        let unit = min(size.width, size.height)
        let surface = size.height * Self.waterLine
        context.fill(
            Path(CGRect(origin: .zero, size: size)),
            with: .linearGradient(
                Gradient(colors: [colors.top, colors.bottom]), startPoint: .zero, endPoint: CGPoint(x: 0, y: surface)
            )
        )
        for star in Self.stars {
            context.fill(star.circle(in: size, unit: unit), with: .color(.white.opacity((1 - light) * 0.75)))
        }
        // The sun crosses the sky from 6 to 18; the moon, from 18 to 6.
        let isDay = (6...18).contains(moment.hour)
        let travel = isDay ? (moment.hour - 6) / 12 : (moment.hour + 6).truncatingRemainder(dividingBy: 24) / 12
        let disc = Dot(x: 0.08 + 0.84 * travel, y: 0.46 - 0.32 * sin(travel * .pi), radius: 0.085)
        let moon = Color(hex: 0xE9EDE3)
        context.fill(
            disc.circle(in: size, unit: unit, scale: 1.7),
            with: .color((isDay ? Color(hex: 0xFFE6A3) : moon).opacity(0.18))
        )
        context.fill(disc.circle(in: size, unit: unit), with: .color(isDay ? Color(hex: 0xF5B83D) : moon))
    }

    // MARK: - Number

    /// Only the number's foot hides behind the hill, whether it is "3" or "365".
    private func number(_ context: GraphicsContext, _ size: CGSize) {
        var glyphs = Self.glyphs(of: String(moment.number), fontSize: size.height * 0.64)
        let room = size.width * 0.5
        if glyphs.boundingRect.width > room {
            let scale = room / glyphs.boundingRect.width
            glyphs = glyphs.applying(CGAffineTransform(scaleX: scale, y: scale))
        }
        let bounds = glyphs.boundingRect
        glyphs = glyphs.offsetBy(
            dx: size.width * 0.06 - bounds.minX,
            dy: size.height * 0.5 + bounds.height * 0.1 - bounds.maxY
        )
        let cream = Color(hex: 0xFFF6E0)
        context.fill(glyphs, with: .color(cream.opacity(moment.isNumberSolid ? 1 : 0.27)))
        if !moment.isNumberSolid {
            let width = min(size.width, size.height) * 0.014
            context.stroke(glyphs, with: .color(cream), style: StrokeStyle(lineWidth: width, lineJoin: .round))
        }
    }

    private static func glyphs(of text: String, fontSize: CGFloat) -> Path {
        let font = UIFont.systemFont(ofSize: fontSize, weight: .black)
        let line = CTLineCreateWithAttributedString(NSAttributedString(string: text, attributes: [.font: font]))
        var path = CGMutablePath() as CGPath
        for run in CTLineGetGlyphRuns(line) as! [CTRun] {
            for index in 0..<CTRunGetGlyphCount(run) {
                var glyph = CGGlyph()
                var position = CGPoint.zero
                CTRunGetGlyphs(run, CFRange(location: index, length: 1), &glyph)
                CTRunGetPositions(run, CFRange(location: index, length: 1), &position)
                // Glyphs are drawn upwards; the canvas grows downwards.
                var transform = CGAffineTransform(a: 1, b: 0, c: 0, d: -1, tx: position.x, ty: 0)
                // The union drops the seams inside and between digits, which the outline would show.
                if let shape = CTFontCreatePathForGlyph(font, glyph, &transform) { path = path.union(shape) }
            }
        }
        return Path(path)
    }

    // MARK: - Land and water

    private func hill(
        _ context: GraphicsContext, _ scene: CGSize, _ full: CGSize, _ color: Color,
        _ left: Double, _ middle: Double, _ right: Double
    ) {
        let (w, h) = (scene.width, scene.height)
        var path = Path()
        path.move(to: CGPoint(x: 0, y: h * left))
        path.addCurve(
            to: CGPoint(x: w, y: h * right),
            control1: CGPoint(x: w * 0.3, y: h * middle), control2: CGPoint(x: w * 0.6, y: h * (middle + 0.1))
        )
        path.addLine(to: CGPoint(x: w, y: full.height))
        path.addLine(to: CGPoint(x: 0, y: full.height))
        context.fill(path, with: .color(color))
    }

    private func wave(at y: CGFloat, _ scene: CGSize, _ full: CGSize) -> Path {
        let step = scene.width / 6
        let lift = scene.height * 0.012
        var path = Path()
        path.move(to: CGPoint(x: 0, y: y))
        for index in 0..<6 {
            path.addQuadCurve(
                to: CGPoint(x: step * CGFloat(index + 1), y: y),
                control: CGPoint(x: step * (CGFloat(index) + 0.5), y: y + (index.isMultiple(of: 2) ? -lift : lift))
            )
        }
        path.addLine(to: CGPoint(x: full.width, y: full.height))
        path.addLine(to: CGPoint(x: 0, y: full.height))
        return path
    }

    // MARK: - Brix and the dam

    private func brix(_ context: GraphicsContext, _ size: CGSize) {
        let image = switch moment.pose {
        case .happy: Image(.brixFeliz)
        case .neutral: Image(.brixNeutro)
        case .worried: Image(.brixTriste)
        }
        let side = min(size.height * 0.62, size.width * 0.52)
        // With no logs only the head is out of the water; on the finished dam he stands on top.
        let sunk = size.height * Self.waterLine + side * 0.52
        let standing = damTop(ValleyMoment.logCount, size) + side * 0.1
        let feet = sunk + (standing - sunk) * CGFloat(moment.logs) / CGFloat(ValleyMoment.logCount)
        context.draw(
            image, in: CGRect(x: size.width * Self.damCenter - side / 2, y: feet - side, width: side, height: side)
        )
    }

    private func damTop(_ count: Int, _ size: CGSize) -> CGFloat {
        size.height * (0.985 - CGFloat(count) * 0.085)
    }

    private func dam(_ context: GraphicsContext, _ size: CGSize) {
        let wood = mix(0x6B4B33, 0x8C6445)
        let lightWood = mix(0x9A7350, 0xC79A70)
        let width = min(size.width * 0.4, size.height * 0.62)
        for index in 0..<moment.logs {
            // One to each side, as if stacked by hand.
            let shift = index.isMultiple(of: 2) ? -0.02 : 0.02
            let log = CGRect(
                x: size.width * (Self.damCenter + shift) - width / 2, y: damTop(index + 1, size),
                width: width, height: size.height * 0.085 * 0.92
            )
            let round = log.height / 2
            context.fill(Path(roundedRect: log, cornerRadius: round), with: .color(wood))
            let shine = CGRect(
                x: log.minX + round, y: log.minY + round * 0.35, width: width - round * 3.4, height: round * 0.27
            )
            context.fill(Path(roundedRect: shine, cornerRadius: round * 0.13), with: .color(lightWood))
            let end = CGPoint(x: log.maxX - round, y: log.midY)
            context.fill(Path(circleAt: end, radius: round * 0.78), with: .color(lightWood))
            context.stroke(Path(circleAt: end, radius: round * 0.38), with: .color(wood), lineWidth: round * 0.16)
        }
    }

    /// Around Brix when the day's goal is reached.
    private func fireflies(_ context: GraphicsContext, _ size: CGSize) {
        let unit = min(size.width, size.height)
        for spark in Self.sparks {
            context.fill(
                spark.circle(in: size, unit: unit, scale: 2.2), with: .color(Color(hex: 0xF5B83D).opacity(0.27))
            )
            context.fill(spark.circle(in: size, unit: unit), with: .color(Color(hex: 0xFFE6A3)))
        }
    }

    // MARK: - Colors

    private func mix(_ night: UInt32, _ day: UInt32) -> Color {
        Color(hex: night).mix(with: Color(hex: day), by: light, in: .device)
    }

    /// The sky at key hours; the colors blend between one and the next.
    private static let skyStops: [(hour: Double, top: UInt32, bottom: UInt32)] = [
        (0, 0x0B1020, 0x1B2A4A), (4.5, 0x101A38, 0x3A3A6B), (6.5, 0x3D4F8F, 0xF2A07B),
        (9, 0x2A78B5, 0x8CCBE3), (15.5, 0x2871AE, 0x93CDE0), (17.8, 0x4B3F86, 0xF58B5B),
        (19.5, 0x1B1F48, 0x5B4382), (21.5, 0x0B1020, 0x1B2A4A), (24, 0x0B1020, 0x1B2A4A),
    ]

    private static func sky(at hour: Double) -> (top: Color, bottom: Color) {
        let next = max(1, skyStops.firstIndex { $0.hour >= hour } ?? skyStops.count - 1)
        let (from, to) = (skyStops[next - 1], skyStops[next])
        let share = min(1, max(0, (hour - from.hour) / (to.hour - from.hour)))
        return (
            Color(hex: from.top).mix(with: Color(hex: to.top), by: share, in: .device),
            Color(hex: from.bottom).mix(with: Color(hex: to.bottom), by: share, in: .device)
        )
    }

    private static let stars = [
        Dot(x: 0.10, y: 0.12, radius: 0.007), Dot(x: 0.46, y: 0.08, radius: 0.009),
        Dot(x: 0.58, y: 0.24, radius: 0.006), Dot(x: 0.70, y: 0.10, radius: 0.007),
        Dot(x: 0.90, y: 0.20, radius: 0.009), Dot(x: 0.95, y: 0.07, radius: 0.006),
        Dot(x: 0.50, y: 0.34, radius: 0.006), Dot(x: 0.30, y: 0.06, radius: 0.006),
    ]

    private static let sparks = [
        Dot(x: 0.56, y: 0.40, radius: 0.012), Dot(x: 0.62, y: 0.18, radius: 0.009),
        Dot(x: 0.93, y: 0.12, radius: 0.011), Dot(x: 0.96, y: 0.44, radius: 0.009),
        Dot(x: 0.80, y: 0.07, radius: 0.008),
    ]
}

/// A circle placed in fractions of the scene.
private struct Dot {
    let x: Double
    let y: Double
    let radius: Double

    func circle(in size: CGSize, unit: CGFloat, scale: Double = 1) -> Path {
        Path(circleAt: CGPoint(x: size.width * x, y: size.height * y), radius: unit * radius * scale)
    }
}

private extension Path {
    init(circleAt center: CGPoint, radius: CGFloat) {
        self.init(ellipseIn: CGRect(x: center.x - radius, y: center.y - radius, width: radius * 2, height: radius * 2))
    }
}

extension Color {
    init(hex: UInt32) {
        self.init(
            red: Double(hex >> 16 & 0xFF) / 255, green: Double(hex >> 8 & 0xFF) / 255, blue: Double(hex & 0xFF) / 255
        )
    }
}

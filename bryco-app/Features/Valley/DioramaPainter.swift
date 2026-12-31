import SwiftUI

/// Draws one instant of the diorama. The numbers are the 3D scene's, shared with Android.
struct DioramaPainter {
    let art: DioramaArt
    let project: ValleyProject
    let seconds: Double
    let size: CGSize

    static let night = Color(hex: 0x14211C)
    private static let firefly = Color(hex: 0xFFD873)
    private static let bolt = Color(hex: 0xFFB02E)
    private static let moon = Color(hex: 0xF2B65A)
    private static let water = Color(hex: 0xBFE4FF)

    /// Distance from the camera to each piece.
    private static let wheelDistance = 11.4
    private static let damDistance = 10.8
    private static let brixDistance = 9.7

    private var camera: CGPoint { DioramaMotion.camera(at: seconds) }

    func paint(_ context: inout GraphicsContext) {
        drawLandscape(context)
        drawMoonlight(context)
        drawRiverGlints(context)
        at(Self.wheelDistance, context) { layer in
            draw(art.mill, in: DioramaArt.millArea, layer)
            draw(art.wheel[DioramaMotion.wheelFrame(at: seconds, frames: art.wheel.count)], in: DioramaArt.wheelArea, layer)
            drawFallingWater(layer)
        }
        at(Self.damDistance, context, draw: drawDam)
        at(Self.brixDistance, context, draw: drawBrix)
        for index in 0..<DioramaMotion.fireflyCount {
            drawFirefly(DioramaMotion.firefly(index, at: seconds), isNear: index % 3 == 0, context)
        }
        drawVignette(context)
    }

    // MARK: - Layers

    /// Each strip is sheared from the slide of its top to that of its bottom, so the river and the
    /// hills really move away from each other, without steps.
    private func drawLandscape(_ context: GraphicsContext) {
        let area = DioramaArt.landscapeArea
        for strip in art.landscape {
            let top = slide(DioramaMotion.groundDistance(y: strip.top))
            let bottom = slide(DioramaMotion.groundDistance(y: strip.bottom))
            let from = point(area.minX + top.x, strip.top + top.y)
            let to = point(area.minX + bottom.x, strip.bottom + bottom.y)
            let height = to.y - from.y
            var layer = context
            layer.concatenate(CGAffineTransform(a: 1, b: 0, c: (to.x - from.x) / height, d: 1, tx: from.x, ty: from.y))
            let extra = 1 + strip.overlap / (strip.bottom - strip.top)
            layer.draw(strip.image, in: CGRect(x: 0, y: 0, width: area.width * size.width, height: height * extra))
        }
    }

    private func drawDam(_ context: GraphicsContext) {
        let stage = DioramaMotion.damStage(completed: project.completedLessons, total: project.totalLessons)
        if project.nextLesson != nil {
            let next = DioramaMotion.damStage(completed: project.completedLessons + 1, total: project.totalLessons)
            var outline = context
            outline.opacity = 0.50 + 0.18 * wave(period: 2.6)
            draw(art.nextDam[next - 1], in: DioramaArt.damArea, outline)
        }
        if stage > 0 {
            draw(art.dam[stage - 1], in: DioramaArt.damArea, context)
        }
    }

    /// A little smaller than the original, so the head clears the progress card, and breathing from the feet.
    private func drawBrix(_ context: GraphicsContext) {
        let scale = 0.86
        let feet = point(0.2, 0.79)
        var layer = context
        layer.translateBy(x: feet.x, y: feet.y)
        layer.scaleBy(x: scale, y: scale * (1 + 0.006 * wave(period: 3.6)))
        layer.translateBy(x: -feet.x, y: -feet.y)
        let area = DioramaArt.brixArea
        draw(art.brix, in: area, layer)
        if DioramaMotion.isBlinking(at: seconds) {
            let eyes = DioramaArt.eyesArea
            draw(art.brixBlink, in: CGRect(
                x: area.minX + eyes.minX * area.width, y: area.minY + eyes.minY * area.height,
                width: eyes.width * area.width, height: eyes.height * area.height
            ), layer)
        }
        drawGlow(Self.bolt, at: CGPoint(x: 0.226, y: 0.548), radius: 0.085, opacity: 0.16 + 0.08 * wave(period: 2.8), layer)
    }

    // MARK: - Light

    private func drawMoonlight(_ context: GraphicsContext) {
        let slide = slide(DioramaMotion.groundDistance(y: 0))
        let center = CGPoint(x: 0.78 + slide.x, y: 0.15 + slide.y)
        drawGlow(Self.moon, at: center, radius: 0.17, opacity: 0.16 + 0.05 * wave(period: 6), context)
    }

    private func drawFirefly(_ firefly: DioramaMotion.Firefly, isNear: Bool, _ context: GraphicsContext) {
        let slide = slide(isNear ? Self.brixDistance - 1.5 : Self.damDistance + 3)
        let center = CGPoint(x: firefly.position.x + slide.x, y: firefly.position.y + slide.y)
        drawGlow(Self.firefly, at: center, radius: isNear ? 0.035 : 0.024, opacity: 0.55 * firefly.glow, context)
        fillCircle(Self.firefly.opacity(firefly.glow), at: center, radius: isNear ? 0.0052 : 0.0036, context)
    }

    /// Darkens the edges and holds the eye in the middle.
    private func drawVignette(_ context: GraphicsContext) {
        let scene = Path(CGRect(origin: .zero, size: size))
        context.fill(scene, with: .linearGradient(
            Gradient(colors: [.black.opacity(0.22), .clear]), startPoint: .zero, endPoint: point(0, 0.3)
        ))
        context.fill(scene, with: .linearGradient(
            Gradient(colors: [.clear, .black.opacity(0.34)]), startPoint: point(0, 0.78), endPoint: point(0, 1)
        ))
    }

    // MARK: - Water

    private static let glints: [(x: Double, y: Double, width: Double)] = [
        (0.52, 0.50, 0.030), (0.58, 0.54, 0.036), (0.55, 0.60, 0.040), (0.50, 0.64, 0.034), (0.62, 0.86, 0.060),
        (0.74, 0.90, 0.075), (0.68, 0.955, 0.085), (0.90, 0.945, 0.065), (0.52, 0.965, 0.060), (0.82, 0.845, 0.050),
    ]

    /// Reflections that come and go on the water in front and on the river's bend.
    private func drawRiverGlints(_ context: GraphicsContext) {
        for (index, glint) in Self.glints.enumerated() {
            let light = wave(period: 2.4 + Double(index % 4) * 0.7, phase: Double(index) * 0.37)
            guard light > 0 else { continue }
            let x = glint.x + 0.006 * wave(period: 7, phase: Double(index) * 0.2)
            let area = rect(CGRect(x: x - glint.width / 2, y: glint.y, width: glint.width, height: 0.005))
            context.fill(Path(ellipseIn: area), with: .color(Self.water.opacity(0.34 * light)))
        }
    }

    /// The thread of water from the spout onto the wheel, and the splashes where it meets the river.
    private func drawFallingWater(_ context: GraphicsContext) {
        let spout = CGPoint(x: 0.892, y: 0.372), splash = CGPoint(x: 0.905, y: 0.775)
        for strand in 0..<3 {
            let x = spout.x - 0.007 * Double(strand)
            var thread = Path()
            thread.move(to: point(x, spout.y))
            thread.addLine(to: point(x - 0.012, spout.y + 0.075))
            context.stroke(
                thread,
                with: .color(Self.water.opacity(0.34 + 0.12 * wave(period: 0.9, phase: Double(strand) * 0.3))),
                style: StrokeStyle(lineWidth: 0.0055 * size.width, lineCap: .round)
            )
        }
        for index in 0..<18 {
            let i = Double(index)
            let life = DioramaMotion.fraction(seconds * (0.9 + Double(index % 4) * 0.13) + i * 0.618)
            let side = DioramaMotion.fraction(i * 0.381) - 0.5
            let from = index % 3 == 0 ? CGPoint(x: spout.x - 0.02, y: spout.y + 0.07) : splash
            fillCircle(
                Self.water.opacity(0.75 * (1 - life)),
                at: CGPoint(x: from.x + side * 0.13 * life, y: from.y - 0.11 * life + 0.17 * life * life),
                radius: 0.0022 + 0.0016 * Double(index % 3),
                context
            )
        }
    }

    // MARK: - Helpers

    private func wave(period: Double, phase: Double = 0) -> Double {
        DioramaMotion.wave(seconds, period: period, phase: phase)
    }

    private func slide(_ distance: Double) -> CGPoint {
        DioramaMotion.slide(distance: distance, camera: camera)
    }

    private func at(_ distance: Double, _ context: GraphicsContext, draw: (GraphicsContext) -> Void) {
        let slide = slide(distance)
        var layer = context
        layer.translateBy(x: slide.x * size.width, y: slide.y * size.height)
        draw(layer)
    }

    private func point(_ x: Double, _ y: Double) -> CGPoint {
        CGPoint(x: x * size.width, y: y * size.height)
    }

    private func rect(_ area: CGRect) -> CGRect {
        CGRect(
            x: area.minX * size.width, y: area.minY * size.height,
            width: area.width * size.width, height: area.height * size.height
        )
    }

    private func draw(_ image: Image, in area: CGRect, _ context: GraphicsContext) {
        context.draw(image, in: rect(area))
    }

    /// `radius` is a fraction of the scene's width.
    private func fillCircle(_ color: Color, at center: CGPoint, radius: Double, _ context: GraphicsContext) {
        context.fill(circle(at: center, radius: radius), with: .color(color))
    }

    private func drawGlow(_ color: Color, at center: CGPoint, radius: Double, opacity: Double, _ context: GraphicsContext) {
        var layer = context
        layer.blendMode = .plusLighter
        layer.fill(circle(at: center, radius: radius), with: .radialGradient(
            Gradient(colors: [color.opacity(opacity), color.opacity(0)]),
            center: point(center.x, center.y), startRadius: 0, endRadius: radius * size.width
        ))
    }

    private func circle(at center: CGPoint, radius: Double) -> Path {
        let center = point(center.x, center.y)
        let reach = radius * size.width
        return Path(ellipseIn: CGRect(x: center.x - reach, y: center.y - reach, width: reach * 2, height: reach * 2))
    }
}

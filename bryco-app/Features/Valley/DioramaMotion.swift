import Foundation

/// The diorama's movement, with the same arithmetic as Android's: everything is a function of time,
/// in seconds, and repeats without a jump. Positions are fractions of the scene, from 0 to 1.
nonisolated enum DioramaMotion {
    static let damStages = 5
    static let fireflyCount = 13

    struct Firefly: Equatable {
        let position: CGPoint
        /// How bright it is, from 0 to 1.
        let glow: Double
    }

    /// How many parts of the dam are standing. A started work never looks empty, nor finished early.
    static func damStage(completed: Int, total: Int) -> Int {
        guard completed > 0, total > 0 else { return 0 }
        guard completed < total else { return damStages }
        let stage = Int((Double(damStages * completed) / Double(total)).rounded())
        return min(max(stage, 1), damStages - 1)
    }

    /// Where the camera is, from -1 to 1 on each axis. The two rhythms differ, so the stroll
    /// doesn't read as back and forth.
    static func camera(at seconds: Double) -> CGPoint {
        CGPoint(x: wave(seconds, period: 14), y: wave(seconds, period: 22))
    }

    /// How much something at `distance` slides as the camera moves. The dam is the axis and stays put.
    static func parallax(distance: Double) -> Double {
        0.32 * (1 / distance - 1 / 10.9)
    }

    /// How far a piece slides, as a fraction of the scene. Less vertically: the camera moves sideways.
    static func slide(distance: Double, camera: CGPoint) -> CGPoint {
        let reach = parallax(distance: distance)
        return CGPoint(x: camera.x * reach, y: camera.y * reach * 0.5)
    }

    private static let ground: [(y: Double, distance: Double)] = [
        (0.30, 40), (0.48, 28), (0.60, 17), (0.76, 10.8), (0.84, 9.7), (1, 8.2),
    ]

    /// The distance of the ground at each height of the picture: far on the horizon, near below.
    static func groundDistance(y: Double) -> Double {
        guard let next = ground.firstIndex(where: { $0.y >= y }) else { return ground[ground.count - 1].distance }
        guard next > 0 else { return ground[0].distance }
        let from = ground[next - 1], to = ground[next]
        return from.distance + (to.distance - from.distance) * (y - from.y) / (to.y - from.y)
    }

    static func wheelFrame(at seconds: Double, frames: Int) -> Int {
        Int(seconds * 14) % frames
    }

    /// Brix blinks now and then, sometimes twice in a row.
    static func isBlinking(at seconds: Double) -> Bool {
        let moment = seconds.truncatingRemainder(dividingBy: 9.4)
        return (3.1...3.24).contains(moment) || (7.6...7.72).contains(moment) || (7.92...8.04).contains(moment)
    }

    /// Each firefly wanders around a place of its own, at its own rhythm, slowly lighting up and fading.
    static func firefly(_ index: Int, at seconds: Double) -> Firefly {
        let i = Double(index)
        let seed = i * 0.618
        let home = CGPoint(x: 0.06 + 0.88 * fraction(i * 0.381 + 0.12), y: 0.40 + 0.48 * fraction(i * 0.618 + 0.3))
        let x = wave(seconds, period: 11 + Double(index % 4) * 2.3, phase: seed)
        let y = wave(seconds, period: 7 + Double(index % 5) * 1.7, phase: seed * 2)
        let light = wave(seconds, period: 3.2 + Double(index % 3) * 0.9, phase: seed * 3)
        return Firefly(
            position: CGPoint(x: home.x + 0.045 * x, y: home.y + 0.05 * y),
            glow: min(max(0.55 + 0.45 * light, 0), 1)
        )
    }

    static func wave(_ seconds: Double, period: Double, phase: Double = 0) -> Double {
        sin(2 * .pi * (seconds / period + phase))
    }

    static func fraction(_ value: Double) -> Double {
        value.truncatingRemainder(dividingBy: 1)
    }
}

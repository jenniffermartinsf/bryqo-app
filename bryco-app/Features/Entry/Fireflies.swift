import SwiftUI

/// Three fireflies drifting over the river. They stay still with Reduce Motion on.
struct Fireflies: View {
    private struct Fly {
        /// Share of the screen, from the top left.
        let position: UnitPoint
        let radius: Double
        let color: Color
        let drift: CGSize
        /// Seconds to drift away and back.
        let period: Double
    }

    private static let flies = [
        Fly(position: .init(x: 0.83, y: 0.625), radius: 4.5, color: EntryPalette.leaf,
            drift: .init(width: -14, height: -22), period: 8.4),
        Fly(position: .init(x: 0.19, y: 0.543), radius: 3.5, color: BryqoTheme.sun,
            drift: .init(width: 18, height: -16), period: 10.2),
        Fly(position: .init(x: 0.71, y: 0.483), radius: 3.5, color: BryqoTheme.sun,
            drift: .init(width: 12, height: 18), period: 9.4)
    ]

    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    var body: some View {
        TimelineView(.animation(minimumInterval: 1 / 30, paused: reduceMotion)) { timeline in
            let time = reduceMotion ? 0 : timeline.date.timeIntervalSinceReferenceDate
            Canvas { context, size in
                for fly in Self.flies {
                    // 0 at the design's position, 1 at the far end of the drift.
                    let away = (1 - cos(2 * .pi * time / fly.period)) / 2
                    let center = CGPoint(
                        x: size.width * fly.position.x + fly.drift.width * away,
                        y: size.height * fly.position.y + fly.drift.height * away
                    )
                    let glow = fly.radius * 2.5
                    context.opacity = 0.9 - 0.6 * away
                    context.fill(
                        Path(ellipseIn: CGRect(x: center.x, y: center.y, width: 0, height: 0).insetBy(dx: -glow, dy: -glow)),
                        with: .radialGradient(
                            Gradient(stops: [
                                .init(color: fly.color, location: 0.15),
                                .init(color: fly.color.opacity(0.35), location: 0.4),
                                .init(color: fly.color.opacity(0), location: 1)
                            ]),
                            center: center, startRadius: 0, endRadius: glow
                        )
                    )
                }
            }
        }
        .allowsHitTesting(false)
    }
}

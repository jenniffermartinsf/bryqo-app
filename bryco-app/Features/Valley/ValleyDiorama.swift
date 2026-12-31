import SwiftUI

/// The valley in 3D: the camera strolls, the wheel turns, the water falls and the fireflies light up.
/// The dam shows the lessons done; the part the next one builds is a green outline, pulsing.
///
/// 30 frames a second are enough for slow movement and spare the battery. With Reduce Motion on, or
/// with the scene off the screen, time stands still.
struct ValleyDiorama: View {
    let project: ValleyProject

    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @State private var art: DioramaArt?
    @State private var start = Date.now
    @State private var isVisible = true

    var body: some View {
        TimelineView(.animation(minimumInterval: 1 / 30, paused: reduceMotion || !isVisible || art == nil)) { timeline in
            Canvas { context, size in
                guard let art else { return }
                let seconds = reduceMotion ? 0 : max(0, timeline.date.timeIntervalSince(start))
                DioramaPainter(art: art, project: project, seconds: seconds, size: size).paint(&context)
            }
        }
        .opacity(art == nil ? 0 : 1)
        .animation(.easeOut(duration: 0.6), value: art == nil)
        .background(DioramaPainter.night)
        .onScrollVisibilityChange(threshold: 0.01) { isVisible = $0 }
        .task {
            guard art == nil else { return }
            art = await DioramaArt.load()
        }
    }
}

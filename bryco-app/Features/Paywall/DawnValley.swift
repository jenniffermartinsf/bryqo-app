import SwiftUI

/// The valley with the dam finished. The night gives way to dawn as the screen opens: the day the
/// person's base begins.
struct DawnValley: View {
    private static let project = ValleyProject(
        unitId: "logica-programacao", unitTitle: "", completedLessons: 1, totalLessons: 1, nextLesson: nil
    )

    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @State private var isDawn = false

    var body: some View {
        ValleyPanorama(project: Self.project)
            .overlay {
                LinearGradient(
                    stops: [
                        .init(color: BryqoTheme.coral.opacity(0.42), location: 0),
                        .init(color: BryqoTheme.sun.opacity(0.30), location: 0.32),
                        .init(color: BryqoTheme.sun.opacity(0), location: 0.72),
                    ],
                    startPoint: .top, endPoint: .bottom
                )
                .blendMode(.plusLighter)
                .opacity(isDawn ? 1 : 0)
            }
            .compositingGroup()
            .accessibilityHidden(true)
            .onAppear {
                withAnimation(reduceMotion ? nil : .easeInOut(duration: 2.4).delay(0.3)) { isDawn = true }
            }
    }
}

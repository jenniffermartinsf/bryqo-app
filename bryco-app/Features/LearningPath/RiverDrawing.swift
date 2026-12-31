import SwiftUI

/// The branches of the river, the lake they reach and Brix at the tip of the current one.
/// Animatable, so the water runs down the beds as `flow` goes from 0 to 1.
struct RiverDrawing: View, Animatable {
    let tracks: [TrackProgress]
    let currentTrackId: String?
    let rowTops: [CGFloat]
    let lakeTop: CGFloat
    /// Brix stays to the left of the texts.
    let brixLimit: CGFloat
    var flow: Double

    static let dryBed = Color(hex: 0x343B35)
    private static let brixSize: CGFloat = 58

    /// Half a line of the title: the branch starts level with the track's name.
    @ScaledMetric(relativeTo: .title2) private var titleCenter: CGFloat = 14

    nonisolated var animatableData: Double {
        get { flow }
        set { flow = newValue }
    }

    var body: some View {
        ZStack(alignment: .topLeading) {
            Canvas { context, size in
                for (index, track) in tracks.enumerated() {
                    drawStream(stream(index), progress: track.progress * flow, context)
                }
                drawLake(context, size)
            }
            if let current = tracks.firstIndex(where: { $0.id == currentTrackId }) {
                let tip = tip(of: current)
                BrixAvatar(mood: .happy, size: Self.brixSize)
                    .offset(
                        x: min(max(tip.x - Self.brixSize / 2, 0), brixLimit - Self.brixSize),
                        y: max(tip.y - Self.brixSize * 0.58, 0)
                    )
            }
        }
    }

    /// It starts beside the name, bends and runs down its own channel to the lake.
    private func stream(_ index: Int) -> Path {
        let spacing = tracks.count > 1 ? min(32, 64 / CGFloat(tracks.count - 1)) : 0
        let channel = 26 + spacing * CGFloat(index)
        let y = rowTops[index] + BryqoTheme.Spacing.md + titleCenter
        var path = Path()
        path.move(to: CGPoint(x: 110, y: y))
        path.addCurve(
            to: CGPoint(x: channel, y: y + 70),
            control1: CGPoint(x: min(channel + 30, 100), y: y), control2: CGPoint(x: channel, y: y + 12)
        )
        path.addLine(to: CGPoint(x: channel, y: lakeTop + 12))
        return path
    }

    private func tip(of index: Int) -> CGPoint {
        let stream = stream(index)
        let progress = tracks[index].progress * flow
        // An empty trim has no point: with no lesson done, Brix is at the source.
        return stream.trimmedPath(from: 0, to: max(progress, 0.001)).currentPoint ?? stream.boundingRect.origin
    }

    private func drawStream(_ stream: Path, progress: Double, _ context: GraphicsContext) {
        context.stroke(stream, with: .color(Self.dryBed), style: StrokeStyle(lineWidth: 22, lineCap: .round))
        guard progress > 0 else { return }
        let water = stream.trimmedPath(from: 0, to: progress)
        context.stroke(water, with: .color(BryqoTheme.river), style: StrokeStyle(lineWidth: 14, lineCap: .round))
        context.stroke(
            water, with: .color(Color(hex: 0xA9D1FF, alpha: 0.7)), style: StrokeStyle(lineWidth: 2.5, lineCap: .round)
        )
    }

    /// The water the branches reach, held by the logs.
    private func drawLake(_ context: GraphicsContext, _ size: CGSize) {
        let wave: CGFloat = 12
        var surface = Path()
        surface.move(to: CGPoint(x: 0, y: lakeTop))
        surface.addCurve(
            to: CGPoint(x: size.width * 0.5, y: lakeTop),
            control1: CGPoint(x: size.width * 0.25, y: lakeTop - wave),
            control2: CGPoint(x: size.width * 0.35, y: lakeTop - wave)
        )
        surface.addCurve(
            to: CGPoint(x: size.width, y: lakeTop),
            control1: CGPoint(x: size.width * 0.65, y: lakeTop + wave),
            control2: CGPoint(x: size.width * 0.75, y: lakeTop + wave)
        )
        var body = surface
        body.addLine(to: CGPoint(x: size.width, y: size.height))
        body.addLine(to: CGPoint(x: 0, y: size.height))
        body.closeSubpath()
        context.fill(body, with: .color(Color(hex: 0x1D3F63)))
        context.stroke(surface, with: .color(BryqoTheme.river), lineWidth: 3)

        let log: CGFloat = 16
        for index in 0..<2 {
            let area = CGRect(x: -log, y: size.height - log * CGFloat(2 - index), width: size.width + log * 2, height: log)
            let shape = Path(roundedRect: area, cornerRadius: log / 2)
            context.fill(shape, with: .color(BryqoTheme.wood))
            context.stroke(shape, with: .color(Color(hex: 0x6E4E32)), lineWidth: 1.5)
        }
    }
}

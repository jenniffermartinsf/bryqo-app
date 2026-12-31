import SwiftUI

/// The current track, always in sight; tapping opens the river with all of them.
struct TrackHeader: View {
    let track: TrackProgress
    let tracks: [TrackProgress]
    let onTap: () -> Void

    var body: some View {
        Button(action: onTap) {
            HStack(spacing: 14) {
                MiniRiver(count: tracks.count, currentIndex: tracks.firstIndex(of: track) ?? 0)
                VStack(alignment: .leading, spacing: 0) {
                    Text(track.title)
                        .font(.title3.weight(.semibold))
                        .foregroundStyle(BryqoTheme.textPrimary)
                    Text(track.summary)
                        .font(.subheadline)
                        .foregroundStyle(BryqoTheme.textSecondary)
                }
                .multilineTextAlignment(.leading)
                .frame(maxWidth: .infinity, alignment: .leading)
                Image(systemName: "chevron.down")
                    .font(.subheadline.weight(.semibold))
                    .foregroundStyle(BryqoTheme.textSecondary)
            }
            .padding(.horizontal, BryqoTheme.Spacing.xl)
            .padding(.vertical, BryqoTheme.Spacing.md)
            .bryqoReadableWidth()
            .contentShape(.rect)
        }
        .buttonStyle(.plain)
        .accessibilityElement(children: .combine)
        .accessibilityHint("Trocar de trilha")
        .background(BryqoTheme.background)
        .overlay(alignment: .bottom) { BryqoTheme.border.frame(height: 1) }
    }
}

/// The river in miniature, with the current track lit.
private struct MiniRiver: View {
    let count: Int
    let currentIndex: Int

    var body: some View {
        Canvas { context, size in
            let step = count > 1 ? 18 / CGFloat(count - 1) : 0
            for index in 0..<count {
                let x = 5 + step * CGFloat(index)
                let y = 5 + step * CGFloat(index) * 0.8
                var stream = Path()
                stream.move(to: CGPoint(x: size.width - 3, y: y))
                stream.addCurve(
                    to: CGPoint(x: x, y: y + 13), control1: CGPoint(x: x + 8, y: y), control2: CGPoint(x: x, y: y + 3)
                )
                stream.addLine(to: CGPoint(x: x, y: size.height - 3))
                context.stroke(
                    stream,
                    with: .color(index == currentIndex ? BryqoTheme.river : RiverDrawing.dryBed),
                    style: StrokeStyle(lineWidth: 5, lineCap: .round)
                )
            }
        }
        .frame(width: 40, height: 40)
        .accessibilityHidden(true)
    }
}

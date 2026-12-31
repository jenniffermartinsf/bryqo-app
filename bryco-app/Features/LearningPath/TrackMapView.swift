import SwiftUI

/// Each track is a branch of the river, running down to the lake. The water covers what is done and
/// Brix stands at its tip, on the current track. The drawing is decorative: every row says it in words.
struct TrackMapView: View {
    let tracks: [TrackProgress]
    let currentTrackId: String?
    let onSelect: (String) -> Void

    @Environment(\.dismiss) private var dismiss
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    /// The water runs once, as the map opens.
    @State private var flow = 0.0

    /// Where the texts start; the river runs on the left.
    private static let textStart: CGFloat = 124

    var body: some View {
        VStack(spacing: 0) {
            HStack(alignment: .firstTextBaseline) {
                Text("Por onde você quer ir?")
                    .font(.title.bold())
                    .foregroundStyle(BryqoTheme.textPrimary)
                    .frame(maxWidth: .infinity, alignment: .leading)
                    .accessibilityAddTraits(.isHeader)
                Button("Fechar", systemImage: "xmark") { dismiss() }
                    .labelStyle(.iconOnly)
                    .font(.headline)
                    .foregroundStyle(BryqoTheme.textPrimary)
                    .frame(width: 44, height: 44)
                    .contentShape(.rect)
            }
            .padding(.leading, BryqoTheme.Spacing.xl)
            .padding(.trailing, BryqoTheme.Spacing.sm)
            .padding(.vertical, BryqoTheme.Spacing.md)

            GeometryReader { geometry in
                ScrollView {
                    river.frame(minHeight: geometry.size.height)
                }
                .scrollBounceBehavior(.basedOnSize)
            }
            // The logs hold the lake at the very bottom of the screen.
            .ignoresSafeArea(edges: .bottom)
        }
        .bryqoReadableWidth()
        .background(BryqoTheme.background)
        .onAppear {
            withAnimation(reduceMotion ? nil : .easeInOut(duration: 0.9)) { flow = 1 }
        }
    }

    private var river: some View {
        VStack(spacing: 0) {
            ForEach(tracks) { track in
                TrackRow(track: track, isCurrent: track.id == currentTrackId) {
                    onSelect(track.id)
                    dismiss()
                }
                .anchorPreference(key: RiverAnchors.self, value: .bounds) { [.track(track.id): $0] }
                .padding(.leading, Self.textStart)
                Spacer(minLength: BryqoTheme.Spacing.md).frame(maxHeight: 72)
            }
            Spacer(minLength: 0)
            lakeText
        }
        .backgroundPreferenceValue(RiverAnchors.self) { anchors in
            GeometryReader { geometry in
                if let lake = anchors[.lake] {
                    RiverDrawing(
                        tracks: tracks,
                        currentTrackId: currentTrackId,
                        rowTops: tracks.map { track in anchors[.track(track.id)].map { geometry[$0].minY } ?? 0 },
                        lakeTop: geometry[lake].minY,
                        brixLimit: Self.textStart,
                        flow: flow
                    )
                }
            }
            .accessibilityHidden(true)
        }
    }

    private var lakeText: some View {
        let completed = tracks.reduce(0) { $0 + $1.completedLessons }
        let total = tracks.reduce(0) { $0 + $1.totalLessons }
        return Text("\(completed) de \(total) lições concluídas")
            .font(.subheadline.weight(.semibold))
            .foregroundStyle(Color(hex: 0xD6E9FF))
            .padding(.top, 24)
            // The logs, and some room above them.
            .padding(.bottom, 40)
            .padding(.leading, Self.textStart + BryqoTheme.Spacing.md)
            .padding(.trailing, BryqoTheme.Spacing.md)
            .frame(maxWidth: .infinity, minHeight: 92, alignment: .topLeading)
            .anchorPreference(key: RiverAnchors.self, value: .bounds) { [.lake: $0] }
    }
}

private enum RiverPart: Hashable {
    case track(String), lake
}

private struct RiverAnchors: PreferenceKey {
    static let defaultValue: [RiverPart: Anchor<CGRect>] = [:]

    static func reduce(value: inout [RiverPart: Anchor<CGRect>], nextValue: () -> [RiverPart: Anchor<CGRect>]) {
        value.merge(nextValue()) { $1 }
    }
}

private struct TrackRow: View {
    let track: TrackProgress
    let isCurrent: Bool
    let onTap: () -> Void

    var body: some View {
        Button(action: onTap) {
            VStack(alignment: .leading, spacing: BryqoTheme.Spacing.xs) {
                Text(track.title)
                    .font(.title2.bold())
                    .foregroundStyle(track.isLocked ? Color(hex: 0xB4BBB4) : BryqoTheme.textPrimary)
                Text(track.subtitle)
                    .font(.subheadline)
                    .foregroundStyle(BryqoTheme.textSecondary)
                Text(status)
                    .font(.subheadline.weight(.semibold))
                    .foregroundStyle(statusColor)
            }
            .multilineTextAlignment(.leading)
            // The spacers give way before the text does.
            .fixedSize(horizontal: false, vertical: true)
            .padding(BryqoTheme.Spacing.md)
            .frame(maxWidth: .infinity, alignment: .leading)
            .contentShape(.rect)
        }
        .buttonStyle(PressScaleButtonStyle())
        .disabled(track.isLocked)
        .accessibilityElement(children: .combine)
        .accessibilityAddTraits(isCurrent ? .isSelected : [])
    }

    private var status: String {
        if track.isLocked {
            return "Abre com mais \(track.lessonsToOpen) \(track.lessonsToOpen == 1 ? "lição" : "lições") da base"
        }
        if track.completedLessons == 0, !isCurrent {
            return "\(track.totalLessons) \(track.totalLessons == 1 ? "lição" : "lições") para descobrir"
        }
        return track.summary
    }

    private var statusColor: Color {
        track.isLocked ? BryqoTheme.sun : isCurrent ? Color(hex: 0x7DBBFF) : BryqoTheme.textPrimary
    }
}

#Preview {
    TrackMapView(
        tracks: [
            TrackProgress(id: "base", title: "Base da programação", subtitle: "Do primeiro algoritmo ao banco de dados.", completedLessons: 11, totalLessons: 41),
            TrackProgress(id: "engenharia", title: "Pensar como engenheiro", subtitle: "Decidir, projetar e manter software.", completedLessons: 3, totalLessons: 28),
            TrackProgress(id: "ia", title: "Fundamentos de IA", subtitle: "LLMs, RAG, agentes e como medir tudo isso.", completedLessons: 0, totalLessons: 16),
        ],
        currentTrackId: "base"
    ) { _ in }
}

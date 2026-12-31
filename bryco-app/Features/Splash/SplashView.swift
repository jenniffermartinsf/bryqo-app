import SwiftUI

/// The opening: the valley is "built" in three steps, then the app shows. Same drawing, colours
/// and timing as Android's.
///
/// The system's launch screen can only be a still image: Brix's medal in the middle of the screen.
/// This view starts from that same picture, then the medal rises to its place while the rest
/// appears around it, so the two read as one opening.
struct SplashView: View {
    static let stepCount = 3

    let onFinished: () -> Void

    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @State private var hasEntered = false
    @State private var completedSteps = 0

    var body: some View {
        GeometryReader { screen in
            let insets = screen.safeAreaInsets
            let screenMiddle = (screen.size.height + insets.top + insets.bottom) / 2

            VStack(spacing: 0) {
                SplashTopBar()
                    .padding(.horizontal, 20)
                    .padding(.vertical, 16)
                    .opacity(hasEntered ? 1 : 0)
                // Android's weights: 2.5 parts of the free height above the logo, 1 below.
                FreeHeight(above: 2.5, below: 1) {
                    VStack(spacing: 0) {
                        medal(screenMiddle: screenMiddle)
                            .background { SplashBraces().fixedSize().opacity(hasEntered ? 1 : 0) }
                        SplashTitle()
                            .opacity(hasEntered ? 1 : 0)
                            .scaleEffect(hasEntered || reduceMotion ? 1 : 0.92)
                            // The medal starts over the title: wait for it to move away.
                            .animation(.easeOut(duration: 0.35).delay(0.3), value: hasEntered)
                    }
                }
                ZStack(alignment: .top) {
                    SplashHills(hasEntered: hasEntered)
                    SplashProgress(completedSteps: completedSteps)
                        .padding(.top, 160)
                }
                .frame(height: SplashHills.height, alignment: .top)
                // Fades as one picture: layer by layer, the river shows through the ground.
                .compositingGroup()
                .opacity(hasEntered ? 1 : 0)
            }
        }
        .background(BryqoTheme.background, ignoresSafeAreaEdges: .all)
        // A second and a half on screen: bigger than this, the text would push the drawing out.
        .dynamicTypeSize(...DynamicTypeSize.accessibility1)
        .compositingGroup()
        .task { await build() }
    }

    /// Starts in the middle of the screen, where the launch image left it. With Reduce Motion it
    /// fades from one place to the other instead of moving.
    private func medal(screenMiddle: CGFloat) -> some View {
        ZStack {
            SplashMedal()
                .visualEffect { [hasEntered] medal, proxy in
                    medal.offset(y: hasEntered ? 0 : screenMiddle - proxy.frame(in: .global).midY)
                }
                .id(reduceMotion && hasEntered)
                .transition(.opacity)
        }
    }

    private func build() async {
        withAnimation(.easeInOut(duration: 0.6)) { hasEntered = true }
        do {
            for step in 1...Self.stepCount {
                try await Task.sleep(for: .milliseconds(450))
                withAnimation(.easeOut(duration: 0.25)) { completedSteps = step }
            }
            try await Task.sleep(for: .milliseconds(200))
            onFinished()
        } catch {
            // The view left the screen before the end: there is nothing to finish.
        }
    }
}

/// Splits the height its content leaves free in two parts, by weight.
private struct FreeHeight: Layout {
    let above: CGFloat
    let below: CGFloat

    func sizeThatFits(proposal: ProposedViewSize, subviews: Subviews, cache: inout ()) -> CGSize {
        let content = subviews.first?.sizeThatFits(ProposedViewSize(width: proposal.width, height: nil)) ?? .zero
        return CGSize(width: proposal.width ?? content.width, height: max(proposal.height ?? 0, content.height))
    }

    func placeSubviews(in bounds: CGRect, proposal: ProposedViewSize, subviews: Subviews, cache: inout ()) {
        guard let content = subviews.first else { return }
        let proposal = ProposedViewSize(width: bounds.width, height: nil)
        let free = max(0, bounds.height - content.sizeThatFits(proposal).height)
        let top = CGPoint(x: bounds.midX, y: bounds.minY + free * above / (above + below))
        content.place(at: top, anchor: .top, proposal: proposal)
    }
}

#Preview {
    SplashView(onFinished: {})
}

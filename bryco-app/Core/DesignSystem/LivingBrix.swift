import SwiftUI

/// Brix alive: he breathes while he waits and, each time `hop` changes, crouches, stretches in the air
/// and squashes as he lands. Each time `cheers` changes, he jumps for joy on the spot. With Reduce
/// Motion he stands still.
struct LivingBrix: View {
    let mood: BrixMood
    let size: CGFloat
    let hop: Int
    var cheers = 0

    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    var body: some View {
        if reduceMotion {
            BrixAvatar(mood: mood, size: size)
        } else {
            BrixAvatar(mood: mood, size: size)
                .phaseAnimator([1.0, 1.03]) { brix, breath in
                    brix.scaleEffect(x: 2 - breath, y: breath, anchor: .bottom)
                } animation: { _ in .easeInOut(duration: 1.5) }
                .keyframeAnimator(initialValue: 1.0, trigger: hop) { brix, stretch in
                    // What he gains in height he loses in width, like something soft.
                    brix.scaleEffect(x: 2 - stretch, y: stretch, anchor: .bottom)
                } keyframes: { _ in
                    CubicKeyframe(0.88, duration: 0.08)
                    CubicKeyframe(1.12, duration: 0.2)
                    CubicKeyframe(1.04, duration: 0.18)
                    CubicKeyframe(0.84, duration: 0.09)
                    SpringKeyframe(1, duration: 0.45, spring: .bouncy)
                }
                .keyframeAnimator(initialValue: 0.0, trigger: cheers) { brix, lift in
                    brix.offset(y: -lift * size)
                } keyframes: { _ in
                    CubicKeyframe(0.3, duration: 0.18)
                    CubicKeyframe(0, duration: 0.16)
                    CubicKeyframe(0.16, duration: 0.14)
                    CubicKeyframe(0, duration: 0.13)
                }
        }
    }
}

#Preview {
    @Previewable @State var hops = 0
    Button { hops += 1 } label: { LivingBrix(mood: .happy, size: 160, hop: hops, cheers: hops) }
}

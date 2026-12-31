import SwiftUI

/// The onboarding's first screen: one promise, and Brix in front of the valley with a piece of
/// code that really runs.
struct PromiseStep: View {
    var body: some View {
        ScrollView {
            VStack(spacing: 0) {
                hero
                Text("Treine lógica de programação na palma da mão.")
                    .bryqoFont(30, relativeTo: .title, weight: .heavy)
                    .foregroundStyle(BryqoTheme.textPrimary)
                    // The largest size at which "programação" fits the line without breaking.
                    .dynamicTypeSize(...DynamicTypeSize.accessibility3)
                    .padding(.top, 28)
                    .accessibilityAddTraits(.isHeader)
                Text("Poucos minutos por dia, sem precisar de computador.")
                    .font(.subheadline)
                    .foregroundStyle(PromiseColors.body)
                    .padding(.top, 10)
            }
            .multilineTextAlignment(.center)
            .padding(.horizontal, BryqoTheme.Spacing.xl)
            .padding(.vertical, BryqoTheme.Spacing.lg)
        }
        .scrollBounceBehavior(.basedOnSize)
    }

    private var hero: some View {
        let shape = RoundedRectangle(cornerRadius: 18)
        return VStack(spacing: 0) {
            greeting
            BrixAvatar(mood: .happy, size: 102)
                .frame(width: 124, height: 124)
                .background(BryqoTheme.optionSelected, in: .circle)
                .overlay { Circle().strokeBorder(PromiseColors.ring, lineWidth: 2) }
                .padding(.top, 12)
            RunningCode()
                .padding(.top, 14)
        }
        .padding(.horizontal, 14)
        .padding(.top, 18)
        .padding(.bottom, 14)
        .frame(maxWidth: .infinity)
        .background { HeroLandscape() }
        .background(BryqoTheme.surface)
        .clipShape(shape)
        .overlay { shape.strokeBorder(BryqoTheme.border) }
        // An illustration: past this size it would push the promise itself off the screen.
        .dynamicTypeSize(...DynamicTypeSize.xLarge)
    }

    private var greeting: some View {
        HStack(spacing: 6) {
            Circle()
                .fill(BryqoTheme.primary)
                .frame(width: 7, height: 7)
            Text("Olá, eu sou o Brix!")
                .font(.system(.footnote, design: .monospaced))
                .foregroundStyle(BryqoTheme.primary)
        }
        .padding(.horizontal, 12)
        .padding(.vertical, 4)
        .background(PromiseColors.pill, in: .capsule)
        .overlay { Capsule().strokeBorder(PromiseColors.ring) }
    }
}

nonisolated enum PromiseColors {
    static let body = Color(hex: 0xB5BDB7)
    static let ring = Color(hex: 0x618E6C)
    static let pill = Color(hex: 0x111512)
    static let hill = Color(hex: 0x1B442B)
    static let river = Color(hex: 0x2A6264)
    static let sun = Color(hex: 0xD4A139)
    static let insetBorder = Color(hex: 0x242B25)
}

/// Hills, river and sun on Android's 350 × 276 grid, stretched to the card.
private struct HeroLandscape: View {
    var body: some View {
        Canvas { context, size in
            let sun = 18 * size.width / 350
            let center = CGPoint(x: 296 * size.width / 350, y: 104 * size.height / 276)
            context.fill(
                Path(ellipseIn: CGRect(x: center.x - sun, y: center.y - sun, width: sun * 2, height: sun * 2)),
                with: .color(PromiseColors.sun)
            )
            context.scaleBy(x: size.width / 350, y: size.height / 276)
            context.fill(band(from: 134) {
                $0.addCurve(to: CGPoint(x: 230, y: 130), control1: CGPoint(x: 90, y: 112), control2: CGPoint(x: 150, y: 146))
                $0.addCurve(to: CGPoint(x: 350, y: 132), control1: CGPoint(x: 290, y: 118), control2: CGPoint(x: 330, y: 124))
            }, with: .color(PromiseColors.hill))
            context.fill(band(from: 200) {
                $0.addCurve(to: CGPoint(x: 350, y: 198), control1: CGPoint(x: 100, y: 192), control2: CGPoint(x: 210, y: 212))
            }, with: .color(PromiseColors.river))
        }
        .accessibilityHidden(true)
    }

    /// A band whose top is `curve`, going down to the bottom of the grid.
    private func band(from start: CGFloat, curve: (inout Path) -> Void) -> Path {
        var path = Path()
        path.move(to: CGPoint(x: 0, y: start))
        curve(&path)
        path.addLine(to: CGPoint(x: 350, y: 276))
        path.addLine(to: CGPoint(x: 0, y: 276))
        path.closeSubpath()
        return path
    }
}

#Preview {
    BryqoScreen { PromiseStep() }
}

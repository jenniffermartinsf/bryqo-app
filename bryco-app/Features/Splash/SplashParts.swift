import SwiftUI

/// The splash's own colours, from the prototype. The background is the theme's.
nonisolated enum SplashColors {
    static let chip = Color(hex: 0x262B27)
    static let chipBorder = Color(hex: 0x323833)
    static let chipText = Color(hex: 0x8FCB9C)
    static let version = Color(hex: 0x9BA39D)
    static let halo = Color(hex: 0x29392D)
    static let ring = Color(hex: 0x618669)
    static let ringGap = Color(hex: 0x313631)
    static let brace = Color(hex: 0x253328)
    static let tagline = Color(hex: 0xB5BDB7)
    static let hillBack = Color(hex: 0x153722)
    static let hillMiddle = Color(hex: 0x2E6942)
    static let river = Color(hex: 0x397F7C)
    static let sun = Color(hex: 0xDEA839)
    static let stepIdle = Color(hex: 0x262B27)
    static let loading = Color(hex: 0xB9C1BB)
}

/// The command that "runs" the opening, and the app's version.
struct SplashTopBar: View {
    @ScaledMetric(relativeTo: .footnote) private var fontSize = 13

    private var version: String {
        Bundle.main.object(forInfoDictionaryKey: "CFBundleShortVersionString") as? String ?? ""
    }

    var body: some View {
        HStack {
            HStack(spacing: 8) {
                Circle()
                    .fill(BryqoTheme.sun)
                    .frame(width: 8, height: 8)
                Text(verbatim: "vale.iniciar()")
                    .foregroundStyle(SplashColors.chipText)
            }
            .padding(.horizontal, 12)
            .padding(.vertical, 6)
            .background(SplashColors.chip, in: .capsule)
            .overlay { Capsule().strokeBorder(SplashColors.chipBorder) }
            .accessibilityHidden(true)

            Spacer()

            Text(verbatim: "v\(version)")
                .foregroundStyle(SplashColors.version)
        }
        .font(.system(size: fontSize, design: .monospaced))
    }
}

/// Brix in his ring. The system's launch screen shows this same drawing as an image
/// (`LaunchMedal`, 210 pt), so a change here needs that image redone.
struct SplashMedal: View {
    static let size: CGFloat = 210

    var body: some View {
        Image("BryqoLogo")
            .resizable()
            .scaledToFill()
            // The circle shows the middle of the art.
            .scaleEffect(1.2)
            .frame(width: 176, height: 176)
            .clipShape(.circle)
            .frame(width: 188, height: 188)
            .background(SplashColors.ringGap, in: .circle)
            .overlay { Circle().strokeBorder(SplashColors.ring, lineWidth: 1.5) }
            .frame(width: Self.size, height: Self.size)
            .background(SplashColors.halo, in: .circle)
            .accessibilityLabel("Brix, o castor do Bryqo, entre chaves de código")
    }
}

/// The code braces that open around the medal.
struct SplashBraces: View {
    var body: some View {
        HStack(spacing: SplashMedal.size + 4) {
            Text(verbatim: "{")
            Text(verbatim: "}")
        }
        .font(.system(size: 40, weight: .light, design: .monospaced))
        .foregroundStyle(SplashColors.brace)
        .accessibilityHidden(true)
    }
}

struct SplashTitle: View {
    @ScaledMetric(relativeTo: .largeTitle) private var titleSize = 32

    var body: some View {
        VStack(spacing: 6) {
            Text(verbatim: "Bryqo")
                .font(.system(size: titleSize, weight: .heavy))
                .tracking(-0.5)
                .foregroundStyle(BryqoTheme.textPrimary)
                .accessibilityAddTraits(.isHeader)
            Text("Pense como programador, um bloco por vez.")
                .font(.subheadline)
                .foregroundStyle(SplashColors.tagline)
                .multilineTextAlignment(.center)
                .fixedSize(horizontal: false, vertical: true)
                .padding(.horizontal, 24)
        }
        .padding(.top, 14)
    }
}

/// One block per step: done, the one being built (it pulses), still to come.
struct SplashProgress: View {
    let completedSteps: Int

    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @State private var isDimmed = false
    @ScaledMetric(relativeTo: .caption) private var fontSize = 12

    var body: some View {
        VStack(spacing: 9) {
            HStack(spacing: 4) {
                ForEach(0..<SplashView.stepCount, id: \.self) { index in
                    RoundedRectangle(cornerRadius: 4)
                        .fill(color(of: index))
                        .frame(width: 56, height: 8)
                        .opacity(index == completedSteps && isDimmed ? 0.55 : 1)
                }
            }
            Text("construindo o vale...")
                .font(.system(size: fontSize, design: .monospaced))
                .foregroundStyle(SplashColors.loading)
        }
        .accessibilityElement(children: .combine)
        .accessibilityValue(Text(Double(completedSteps) / Double(SplashView.stepCount), format: .percent.precision(.fractionLength(0))))
        .task {
            guard !reduceMotion else { return }
            while !Task.isCancelled {
                withAnimation(.easeInOut(duration: 0.5)) { isDimmed.toggle() }
                try? await Task.sleep(for: .milliseconds(500))
            }
        }
    }

    private func color(of index: Int) -> Color {
        if index < completedSteps { return BryqoTheme.primary }
        return index == completedSteps ? BryqoTheme.sun : SplashColors.stepIdle
    }
}

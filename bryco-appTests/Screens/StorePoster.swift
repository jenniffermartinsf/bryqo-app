import SwiftUI
@testable import bryco_app

/// One App Store picture: a real screen in a device, standing in the night valley.
/// The landscape continues from one picture to the next, so swiping the gallery walks along the river.
struct StorePoster: View {
    enum Glow { case green, blue, amber }
    enum Guest { case glasses, thinking, happy }

    struct Look {
        let title: String
        let line: String
        let glow: Glow
        let guest: Guest?

        init(_ title: String, _ line: String, glow: Glow, guest: Guest? = nil) {
            self.title = title
            self.line = line
            self.glow = glow
            self.guest = guest
        }
    }

    let look: Look
    let index: Int
    let screen: UIImage
    let isPad: Bool

    var body: some View {
        GeometryReader { proxy in
            let size = proxy.size
            let deviceWidth = size.width * (isPad ? 0.66 : 0.76)
            let deviceTop = size.height * (isPad ? 0.215 : 0.2)
            ZStack(alignment: .top) {
                StoreValley(index: index, isPad: isPad)
                StoreGlow(glow: look.glow)
                    .frame(width: size.width * 1.5, height: size.height * 0.8)
                    .position(x: size.width / 2, y: size.height * 0.52)
                StoreFireflies(index: index, glow: look.glow)
                StoreDevice(screen: screen, width: deviceWidth, isPad: isPad)
                    .offset(y: deviceTop)
                StoreForeground(index: index)
                guest(in: size)
                titles(width: size.width)
                    .padding(.top, size.height * (isPad ? 0.06 : 0.07))
            }
            .frame(width: size.width, height: size.height)
            .clipped()
        }
        .ignoresSafeArea()
        .background(Color(hex: 0x060D0A).ignoresSafeArea())
    }

    private func titles(width: CGFloat) -> some View {
        VStack(spacing: width * 0.012) {
            Text(look.title)
                .font(.system(size: width * (isPad ? 0.088 : 0.108), weight: .heavy, design: .rounded))
                .foregroundStyle(.white)
            Text(look.line)
                .font(.system(size: width * (isPad ? 0.042 : 0.054), weight: .semibold, design: .rounded))
                .foregroundStyle(Color(hex: 0xA6E6B5))
        }
        .lineLimit(1)
        .minimumScaleFactor(0.7)
        .shadow(color: .black.opacity(0.6), radius: 12, y: 4)
        .frame(width: width * 0.9)
    }

    @ViewBuilder
    private func guest(in size: CGSize) -> some View {
        let unit = size.width * (isPad ? 0.7 : 1)
        switch look.guest {
        case .glasses:
            if let brix = UIImage(named: "store-brix-oculos", in: Bundle(for: StoreArt.self), with: nil) {
                let side = unit * 0.66
                Image(uiImage: brix)
                    .resizable()
                    .frame(width: side, height: side)
                    .shadow(color: .black.opacity(0.55), radius: 22, y: 6)
                    .position(x: size.width - side * 0.43, y: size.height - side * 0.49)
            }
        case .thinking: standing("BrixPensativo", side: unit * 0.5, x: 0.2, in: size)
        case .happy: standing("BrixFeliz", side: unit * 0.44, x: 0.8, in: size)
        case nil: EmptyView()
        }
    }

    private func standing(_ name: String, side: CGFloat, x: CGFloat, in size: CGSize) -> some View {
        Image(name)
            .resizable()
            .scaledToFit()
            .frame(width: side, height: side)
            .shadow(color: .black.opacity(0.55), radius: 16, y: 8)
            .position(x: size.width * x, y: size.height - side * 0.54)
    }
}

/// Finds the pictures that only the tests carry.
private final class StoreArt {}

/// The app's own landscape. On iPhone one drawing spans two pictures and is mirrored for the next two,
/// on iPad it spans one, so the edges always meet.
private struct StoreValley: View {
    let index: Int
    let isPad: Bool

    var body: some View {
        GeometryReader { proxy in
            let size = proxy.size
            let span = isPad ? 1 : 2
            let width = size.width * CGFloat(span)
            let height = width * 790 / 1080
            let mirrored = (index / span) % 2 == 1
            ZStack(alignment: .bottomLeading) {
                Color(hex: 0x060D0A)
                if let path = Bundle.main.url(forResource: "valley-landscape", withExtension: "webp")?.path(),
                   let valley = UIImage(contentsOfFile: path) {
                    Image(uiImage: valley)
                        .resizable()
                        .frame(width: width, height: height)
                        .scaleEffect(x: mirrored ? -1 : 1)
                        .blur(radius: size.width * 0.004, opaque: true)
                        .mask {
                            LinearGradient(colors: [.clear, .black], startPoint: .top, endPoint: .init(x: 0.5, y: 0.3))
                        }
                        .offset(x: -size.width * CGFloat(index % span), y: -size.height * 0.02)
                }
                LinearGradient(
                    stops: [
                        .init(color: Color(hex: 0x060D0A), location: 0.12),
                        .init(color: Color(hex: 0x07140E, alpha: 0.35), location: 0.5),
                        .init(color: Color(hex: 0x06100B, alpha: 0.55), location: 1),
                    ],
                    startPoint: .top, endPoint: .bottom
                )
            }
            .frame(width: size.width, height: size.height, alignment: .bottomLeading)
            .clipped()
        }
    }
}

private struct StoreGlow: View {
    let glow: StorePoster.Glow

    private var color: Color {
        switch glow {
        case .green: Color(hex: 0x5FE08A)
        case .blue: Color(hex: 0x4FB3E8)
        case .amber: Color(hex: 0xF5B83D)
        }
    }

    var body: some View {
        ZStack {
            if glow == .amber { rays }
            EllipticalGradient(
                stops: [
                    .init(color: color.opacity(0.85), location: 0),
                    .init(color: color.opacity(0.72), location: 0.5),
                    .init(color: color.opacity(0.2), location: 0.78),
                    .init(color: color.opacity(0), location: 1),
                ],
                center: .center
            )
        }
        .blendMode(.screen)
    }

    private var rays: some View {
        Canvas { context, size in
            let center = CGPoint(x: size.width / 2, y: size.height / 2)
            for step in 0..<14 {
                let angle = Double(step) / 14 * 2 * .pi + 0.12
                var ray = Path()
                ray.move(to: center)
                for edge in [angle, angle + 0.2] {
                    ray.addLine(to: CGPoint(x: center.x + cos(edge) * size.height, y: center.y + sin(edge) * size.height))
                }
                context.fill(ray, with: .radialGradient(
                    Gradient(colors: [color.opacity(0.5), color.opacity(0)]),
                    center: center, startRadius: 0, endRadius: size.height * 0.52
                ))
            }
        }
    }
}

private struct StoreFireflies: View {
    let index: Int
    let glow: StorePoster.Glow

    var body: some View {
        Canvas { context, size in
            var seed = UInt64(index + 3) &* 7919
            func next() -> Double {
                seed = (seed &* 1_103_515_245 &+ 12345) % 2_147_483_648
                return Double(seed) / 2_147_483_648
            }
            for _ in 0..<34 {
                let point = CGPoint(x: next() * size.width, y: (0.18 + next() * 0.78) * size.height)
                let radius = size.width * (0.002 + next() * 0.004)
                let color = next() > 0.45 ? Color(hex: 0xFFD978) : Color(hex: 0xA8F5BE)
                let halo = radius * 5
                context.fill(
                    Path(ellipseIn: CGRect(x: point.x - halo, y: point.y - halo, width: halo * 2, height: halo * 2)),
                    with: .radialGradient(Gradient(colors: [color.opacity(0.55), color.opacity(0)]), center: point, startRadius: 0, endRadius: halo)
                )
                context.fill(
                    Path(ellipseIn: CGRect(x: point.x - radius, y: point.y - radius, width: radius * 2, height: radius * 2)),
                    with: .color(color)
                )
            }
        }
    }
}

/// The dark bank with grass in front of the device, one curve along all the pictures.
private struct StoreForeground: View {
    let index: Int

    var body: some View {
        Canvas { context, size in
            func bank(_ x: CGFloat) -> CGFloat {
                let along = Double(x / size.width) + Double(index)
                return size.height * (0.963 + 0.012 * sin(along * 2.1) + 0.008 * sin(along * 5.3 + 1))
            }
            var ground = Path()
            ground.move(to: CGPoint(x: 0, y: size.height))
            for step in 0...80 {
                let x = size.width * CGFloat(step) / 80
                ground.addLine(to: CGPoint(x: x, y: bank(x)))
            }
            ground.addLine(to: CGPoint(x: size.width, y: size.height))
            let shade = GraphicsContext.Shading.linearGradient(
                Gradient(colors: [Color(hex: 0x123420), Color(hex: 0x06120B)]),
                startPoint: CGPoint(x: 0, y: size.height * 0.92), endPoint: CGPoint(x: 0, y: size.height)
            )
            context.fill(ground, with: shade)
            for blade in 0..<70 {
                let noise = abs(sin(Double(blade + index * 70) * 12.9898) * 43758.5453).truncatingRemainder(dividingBy: 1)
                let x = size.width * (CGFloat(blade) + CGFloat(noise)) / 70
                let height = size.width * (0.018 + 0.04 * noise)
                let lean = (noise - 0.5) * height
                var grass = Path()
                let base = bank(x) + 3
                grass.move(to: CGPoint(x: x - size.width * 0.005, y: base))
                grass.addQuadCurve(to: CGPoint(x: x + lean, y: base - height), control: CGPoint(x: x, y: base - height * 0.6))
                grass.addQuadCurve(to: CGPoint(x: x + size.width * 0.005, y: base), control: CGPoint(x: x + size.width * 0.005, y: base - height * 0.5))
                context.fill(grass, with: shade)
            }
        }
    }
}

private struct StoreDevice: View {
    let screen: UIImage
    let width: CGFloat
    let isPad: Bool

    var body: some View {
        let bezel = width * (isPad ? 0.026 : 0.022)
        let rim = width * 0.009
        let inner = width - (bezel + rim) * 2
        let unit = inner / screen.size.width
        let radius = (isPad ? 30 : 62) * unit
        Image(uiImage: screen)
            .resizable()
            .scaledToFit()
            .frame(width: inner)
            .overlay(alignment: .top) { if !isPad { statusBar(unit) } }
            .clipShape(.rect(cornerRadius: radius, style: .continuous))
            .padding(bezel)
            .background(.black, in: .rect(cornerRadius: radius + bezel, style: .continuous))
            .padding(rim)
            .background(metal, in: .rect(cornerRadius: radius + bezel + rim, style: .continuous))
            .background(alignment: .topLeading) { if !isPad { buttons } }
            .shadow(color: .black.opacity(0.6), radius: width * 0.07, y: width * 0.04)
    }

    private var metal: LinearGradient {
        LinearGradient(
            colors: [Color(hex: 0xA9B0AB), Color(hex: 0x4B524E), Color(hex: 0x7D8580), Color(hex: 0x2E3431)],
            startPoint: .topLeading, endPoint: .bottomTrailing
        )
    }

    private var buttons: some View {
        ZStack(alignment: .topLeading) {
            ForEach([(0.34, 0.07), (0.47, 0.13), (0.64, 0.13)], id: \.0) { top, length in
                key(length).offset(x: -width * 0.006, y: width * top)
            }
            key(0.21).offset(x: width - width * 0.006, y: width * 0.54)
        }
    }

    private func key(_ length: CGFloat) -> some View {
        Capsule().fill(Color(hex: 0x6B736E)).frame(width: width * 0.012, height: width * length)
    }

    private func statusBar(_ unit: CGFloat) -> some View {
        ZStack {
            Capsule().fill(.black).frame(width: 125 * unit, height: 37 * unit)
            HStack {
                Text(verbatim: "9:41").padding(.leading, 52 * unit)
                Spacer()
                HStack(spacing: 6 * unit) {
                    Image(systemName: "cellularbars")
                    Image(systemName: "wifi")
                    Image(systemName: "battery.100percent")
                }
                .padding(.trailing, 32 * unit)
            }
            .font(.system(size: 17 * unit, weight: .semibold))
            .foregroundStyle(.white)
        }
        .padding(.top, 14 * unit)
    }
}

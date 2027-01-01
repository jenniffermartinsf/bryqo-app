import SwiftUI
import Testing
import UIKit
@testable import bryco_app

/// The App Store pictures: real screens, each under one sentence. Same folder rule as `ScreenCaptureTests`.
@MainActor
@Suite("App Store pictures", .serialized, .enabled(if: ScreenCapture.isOn))
struct StoreCaptureTests {
    private static let folder = ScreenCapture.folder.deletingLastPathComponent()
        .appending(path: "fastlane/screenshots/pt-BR")

    enum Picture: Int, CaseIterable {
        case valley = 1, learn, challenge, training, done, achievements

        var screen: ScreenCaptureTests.Screen {
            switch self {
            case .valley: .valley
            case .learn: .tabs
            case .challenge: .challenge
            case .training: .training
            case .done: .done
            case .achievements: .achievements
            }
        }

        /// Broken by hand, so that no line ends up with a single word.
        var sentence: String {
            switch self {
            case .valley: "Aprenda a pensar\ncomo programador"
            case .learn: "3 trilhas, 85 lições,\na partir do zero"
            case .challenge: "Monte o código\ncom blocos e execute"
            case .training: "Treino novo todo dia,\nem poucos minutos"
            case .done: "Cada lição constrói\num pedaço do seu vale"
            case .achievements: "Sua base cresce\num dia de cada vez"
            }
        }
    }

    @Test(arguments: Picture.allCases)
    func picture(_ picture: Picture) async throws {
        for (device, size) in [("iphone", ScreenSize.storePhone), ("ipad", ScreenSize.storePad)] {
            let samples = await SampleScreens(name: "Ana")
            let screen = try await ScreenCapture.draw(samples.view(picture.screen), at: size, settling: .seconds(3))
            let poster = try await ScreenCapture.draw(
                StorePoster(sentence: picture.sentence, screen: screen, isPad: device == "ipad"), at: size
            )
            #expect(poster.size.width * poster.scale == size.size.width * size.scale)
            try FileManager.default.createDirectory(at: Self.folder, withIntermediateDirectories: true)
            try #require(poster.jpegData(compressionQuality: 0.92))
                .write(to: Self.folder.appending(path: "\(device)_0\(picture.rawValue).jpg"))
        }
    }
}

private struct StorePoster: View {
    let sentence: String
    let screen: UIImage
    let isPad: Bool

    var body: some View {
        GeometryReader { proxy in
            let width = proxy.size.width
            let shape = RoundedRectangle(cornerRadius: isPad ? 40 : 50, style: .continuous)
            VStack(spacing: width * 0.07) {
                Text(sentence)
                    .font(.system(size: width * (isPad ? 0.065 : 0.084), weight: .heavy, design: .rounded))
                    .foregroundStyle(BryqoTheme.onPrimary)
                    .multilineTextAlignment(.center)
                    .minimumScaleFactor(0.8)
                    .frame(width: width * 0.94, height: width * (isPad ? 0.17 : 0.22))
                Image(uiImage: screen)
                    .resizable()
                    .scaledToFit()
                    .clipShape(shape)
                    .padding(isPad ? 14 : 9)
                    .background(Color(hex: 0x0B0E0C), in: RoundedRectangle(cornerRadius: isPad ? 54 : 59, style: .continuous))
                    .frame(width: width * (isPad ? 0.8 : 0.84))
            }
            .padding(.top, width * (isPad ? 0.05 : 0.1))
            .frame(width: width, height: proxy.size.height, alignment: .top)
            .clipped()
        }
        .ignoresSafeArea()
        .background(BryqoTheme.primary.ignoresSafeArea())
    }
}

import SwiftUI
import Testing
import UIKit
@testable import bryco_app

/// The App Store pictures: real screens, each in a stretch of the same night valley. Same folder rule as `ScreenCaptureTests`.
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

        /// The party is drawn with the braces open around Brix.
        var settling: Duration { self == .done ? .seconds(1.6) : .seconds(3) }

        var poster: StorePoster.Look {
            switch self {
            case .valley: .init("Pense em código", "Lógica de programação do zero", glow: .green, guest: .glasses)
            case .learn: .init("Siga a trilha", "3 trilhas e 85 lições curtas", glow: .blue)
            case .challenge: .init("Monte e execute", "Desafios de código com blocos", glow: .green)
            case .training: .init("Treine todo dia", "Uma prática rápida por dia", glow: .blue, guest: .thinking)
            case .done: .init("Comemore cada lição", "E veja o seu vale crescer", glow: .amber)
            case .achievements: .init("Mantenha o ritmo", "Sequência, níveis e marcos", glow: .green)
            }
        }
    }

    @Test(arguments: Picture.allCases)
    func picture(_ picture: Picture) async throws {
        for (device, size) in [("iphone", ScreenSize.storePhone), ("ipad", ScreenSize.storePad)] {
            let samples = await SampleScreens(name: "Ana")
            let screen = try await ScreenCapture.draw(samples.view(picture.screen), at: size, settling: picture.settling)
            let poster = try await ScreenCapture.draw(
                StorePoster(look: picture.poster, index: picture.rawValue - 1, screen: screen, isPad: device == "ipad"), at: size
            )
            #expect(poster.size.width * poster.scale == size.size.width * size.scale)
            try FileManager.default.createDirectory(at: Self.folder, withIntermediateDirectories: true)
            try #require(poster.jpegData(compressionQuality: 0.92))
                .write(to: Self.folder.appending(path: "\(device)_0\(picture.rawValue).jpg"))
        }
    }
}

import BryqoDomain
import SwiftUI
import Testing
@testable import bryco_app

/// Every screen in every size, to look at: `mkdir .capturas` and run this suite.
@MainActor
@Suite("Screens in every size", .serialized, .enabled(if: ScreenCapture.isOn))
struct ScreenCaptureTests {
    enum Screen: String, CaseIterable {
        case age, onboarding, entry, paywall, tabs, valley, lesson, done, training, workshop, challenge
        case review, backpack, achievements, profile, reminder, update
    }

    @Test("At the usual text size", arguments: Screen.allCases)
    func usualText(screen: Screen) async throws {
        for size in ScreenSize.all {
            let image = try await ScreenCapture.draw(await SampleScreens().view(screen), at: size)
            #expect(image.size == size.size)
            try ScreenCapture.save(image, "tamanhos/\(screen.rawValue)/\(size).png")
        }
    }

    @Test("At the largest text size", arguments: Screen.allCases)
    func largestText(screen: Screen) async throws {
        for size in ScreenSize.all where ["se", "se-deitado", "duo-fechado", "ipad-13"].contains(size.description) {
            let size = size.withText(.accessibilityExtraExtraExtraLarge)
            let image = try await ScreenCapture.draw(await SampleScreens().view(screen), at: size)
            try ScreenCapture.save(image, "texto-grande/\(screen.rawValue)/\(size).png")
        }
    }
}

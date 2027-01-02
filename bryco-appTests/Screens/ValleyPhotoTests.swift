import SwiftUI
import Testing
import UIKit
@testable import bryco_app

/// The photo picked in the profile is also the one beside the name, on the Vale.
@MainActor
@Suite("Valley photo")
struct ValleyPhotoTests {
    @Test("The Vale shows the picked photo, and the Brix again when it's removed")
    func photoBesideTheName() async throws {
        let screens = await SampleScreens()
        let magenta = UIGraphicsImageRenderer(size: CGSize(width: 300, height: 300)).jpegData(withCompressionQuality: 0.9) {
            UIColor.magenta.setFill()
            $0.fill(CGRect(x: 0, y: 0, width: 300, height: 300))
        }
        try await screens.appState.setAvatar(magenta)
        let size = try #require(ScreenSize.all.first)

        let withPhoto = try await ScreenCapture.draw(screens.view(.valley), at: size)
        if ScreenCapture.isOn { try ScreenCapture.save(withPhoto, "vale-com-foto.png") }
        #expect(try magentaShare(of: withPhoto) > 0)

        await screens.appState.removeAvatar()
        let withBrix = try await ScreenCapture.draw(screens.view(.valley), at: size)
        #expect(try magentaShare(of: withBrix) == 0)
    }

    private func magentaShare(of image: UIImage) throws -> Double {
        let (width, height) = (Int(image.size.width), Int(image.size.height))
        var pixels = [UInt8](repeating: 0, count: width * height * 4)
        let context = try #require(CGContext(
            data: &pixels, width: width, height: height, bitsPerComponent: 8, bytesPerRow: width * 4,
            space: CGColorSpaceCreateDeviceRGB(), bitmapInfo: CGImageAlphaInfo.premultipliedLast.rawValue
        ))
        context.draw(try #require(image.cgImage), in: CGRect(x: 0, y: 0, width: width, height: height))
        let magenta = stride(from: 0, to: pixels.count, by: 4).count {
            pixels[$0] > 200 && pixels[$0 + 1] < 60 && pixels[$0 + 2] > 200
        }
        return Double(magenta) / Double(width * height)
    }
}

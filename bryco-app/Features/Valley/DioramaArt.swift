import SwiftUI
import UIKit

/// The diorama's layers, each rendered in 3D on its own: what is behind every piece exists, so they
/// can slide over one another. Each covers a part of the scene, in fractions of its size.
struct DioramaArt {
    /// The landscape in horizontal strips: each slides by the distance of the ground at its height.
    let landscape: [LandscapeStrip]
    let mill: Image
    /// The frames of the wheel turning.
    let wheel: [Image]
    /// One picture per part built, each with the ones before it.
    let dam: [Image]
    /// The same pictures in green: the part the next lesson will build.
    let nextDam: [Image]
    let brix: Image
    /// Only the strip with the eyes, closed.
    let brixBlink: Image

    struct LandscapeStrip {
        let image: Image
        /// Where it starts and ends in the scene.
        let top: Double
        let bottom: Double
        /// How much of its height repeats the next strip, so no seam shows between them.
        let overlap: Double
    }

    nonisolated static let landscapeArea = CGRect(x: -0.03, y: -0.03, width: 1.06, height: 1.06)
    nonisolated static let millArea = CGRect(x: 0.70, y: 0.27, width: 0.33, height: 0.54)
    nonisolated static let wheelArea = CGRect(x: 0.70, y: 0.35, width: 0.33, height: 0.46)
    nonisolated static let damArea = CGRect(x: 0.33, y: 0.55, width: 0.62, height: 0.33)
    nonisolated static let brixArea = CGRect(x: -0.03, y: 0.22, width: 0.41, height: 0.60)
    /// The eyes, inside Brix's picture.
    nonisolated static let eyesArea = CGRect(x: 0.25, y: 0.10, width: 0.75, height: 0.20)
}

extension DioramaArt {
    /// Reads and decodes the pictures off the main thread. `nil` only if the app's files are damaged.
    @concurrent
    nonisolated static func load() async -> DioramaArt? {
        guard let landscape = picture("landscape"), let mill = picture("mill"), let wheel = picture("wheel"),
              let brix = picture("brix"), let blink = picture("brix-blink") else { return nil }
        let dam = (1...DioramaMotion.damStages).compactMap { picture("dam-\($0)") }
        guard dam.count == DioramaMotion.damStages else { return nil }
        return DioramaArt(
            landscape: strips(of: landscape),
            mill: image(mill),
            wheel: frames(of: wheel),
            dam: dam.map(image),
            nextDam: dam.map { image(tinted($0) ?? $0) },
            brix: image(brix),
            brixBlink: image(blink)
        )
    }

    private nonisolated static func image(_ picture: CGImage) -> Image {
        Image(decorative: picture, scale: 1)
    }

    private nonisolated static func picture(_ name: String) -> CGImage? {
        guard let url = Bundle.main.url(forResource: "valley-\(name)", withExtension: "webp") else { return nil }
        return UIImage(contentsOfFile: url.path)?.preparingForDisplay()?.cgImage
    }

    private nonisolated static func strips(of picture: CGImage, count: Int = 24) -> [LandscapeStrip] {
        (0..<count).compactMap { row in
            let top = picture.height * row / count
            let bottom = picture.height * (row + 1) / count
            let end = min(bottom + 2, picture.height)
            let area = CGRect(x: 0, y: top, width: picture.width, height: end - top)
            guard let strip = picture.cropping(to: area) else { return nil }
            let scale = landscapeArea.height / Double(picture.height)
            return LandscapeStrip(
                image: image(strip),
                top: landscapeArea.minY + Double(top) * scale,
                bottom: landscapeArea.minY + Double(bottom) * scale,
                overlap: Double(end - bottom) * scale
            )
        }
    }

    /// The 4 × 4 sheet, one picture per frame.
    private nonisolated static func frames(of sheet: CGImage, columns: Int = 4) -> [Image] {
        let width = sheet.width / columns, height = sheet.height / columns
        return (0..<columns * columns).compactMap { frame in
            sheet.cropping(to: CGRect(
                x: frame % columns * width, y: frame / columns * height, width: width, height: height
            )).map(image)
        }
    }

    private nonisolated static func tinted(_ picture: CGImage) -> CGImage? {
        let area = CGRect(x: 0, y: 0, width: picture.width, height: picture.height)
        let format = UIGraphicsImageRendererFormat()
        format.scale = 1
        return UIGraphicsImageRenderer(size: area.size, format: format).image { context in
            UIImage(cgImage: picture).draw(in: area)
            UIColor(BryqoTheme.primary.opacity(0.62)).setFill()
            context.fill(area, blendMode: .sourceAtop)
        }.cgImage
    }
}

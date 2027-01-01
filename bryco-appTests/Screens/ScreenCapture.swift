import SwiftUI
import Testing
import UIKit

/// Draws a screen in a window of any size and saves the picture in `.capturas/`, which git ignores.
/// The tests that use it only run while that folder exists.
@MainActor
enum ScreenCapture {
    nonisolated static let folder = URL(filePath: #filePath)
        .deletingLastPathComponent().deletingLastPathComponent().deletingLastPathComponent()
        .appending(path: ".capturas")

    nonisolated static var isOn: Bool { FileManager.default.fileExists(atPath: folder.path()) }

    static func draw(_ view: some View, at screen: ScreenSize, settling: Duration = .seconds(1.2)) async throws -> UIImage {
        let scene = try #require(UIApplication.shared.connectedScenes.compactMap { $0 as? UIWindowScene }.first)
        let window = UIWindow(windowScene: scene)
        window.frame = CGRect(origin: .zero, size: screen.size)
        window.traitOverrides.horizontalSizeClass = screen.horizontal
        window.traitOverrides.verticalSizeClass = screen.vertical
        window.traitOverrides.preferredContentSizeCategory = screen.textSize
        window.traitOverrides.userInterfaceStyle = .dark
        window.traitOverrides.displayScale = screen.scale
        let host = UIHostingController(rootView: view)
        window.rootViewController = host
        window.isHidden = false
        defer { window.isHidden = true }
        // What this iPhone already takes from the window counts toward the size being drawn.
        window.layoutIfNeeded()
        let own = window.safeAreaInsets
        host.additionalSafeAreaInsets = UIEdgeInsets(
            top: screen.safeArea.top - own.top, left: screen.safeArea.left - own.left,
            bottom: screen.safeArea.bottom - own.bottom, right: screen.safeArea.right - own.right
        )
        try await Task.sleep(for: settling)
        let format = UIGraphicsImageRendererFormat()
        format.scale = screen.scale
        // The store refuses pictures with transparency.
        format.opaque = true
        format.preferredRange = .standard
        return UIGraphicsImageRenderer(size: screen.size, format: format).image { _ in
            window.drawHierarchy(in: window.bounds, afterScreenUpdates: true)
        }
    }

    static func save(_ image: UIImage, _ path: String) throws {
        let file = folder.appending(path: path)
        try FileManager.default.createDirectory(at: file.deletingLastPathComponent(), withIntermediateDirectories: true)
        try #require(image.pngData()).write(to: file)
    }
}

import UIKit

/// The windows the app has to fit in, in points. Drawn inside the iPhone that runs the tests, so
/// checking a size needs no other simulator.
struct ScreenSize: CustomStringConvertible {
    let description: String
    let size: CGSize
    let safeArea: UIEdgeInsets
    let horizontal: UIUserInterfaceSizeClass
    let vertical: UIUserInterfaceSizeClass
    var scale: CGFloat = 1
    var textSize: UIContentSizeCategory = .large

    private init(
        _ name: String, _ width: CGFloat, _ height: CGFloat, safeArea: UIEdgeInsets,
        _ horizontal: UIUserInterfaceSizeClass, _ vertical: UIUserInterfaceSizeClass, scale: CGFloat = 1
    ) {
        description = name
        size = CGSize(width: width, height: height)
        self.safeArea = safeArea
        self.horizontal = horizontal
        self.vertical = vertical
        self.scale = scale
    }

    private static let island = UIEdgeInsets(top: 62, left: 0, bottom: 34, right: 0)
    private static let islandOnTheSide = UIEdgeInsets(top: 0, left: 62, bottom: 21, right: 62)
    private static let padBars = UIEdgeInsets(top: 32, left: 0, bottom: 20, right: 0)

    static let all: [ScreenSize] = [
        .init("se", 375, 667, safeArea: UIEdgeInsets(top: 20, left: 0, bottom: 0, right: 0), .compact, .regular),
        .init("se-deitado", 667, 375, safeArea: .zero, .compact, .compact),
        .init("17", 402, 874, safeArea: island, .compact, .regular),
        .init("17-deitado", 874, 402, safeArea: islandOnTheSide, .compact, .compact),
        .init("pro-max", 440, 956, safeArea: island, .compact, .regular),
        .init("pro-max-deitado", 956, 440, safeArea: islandOnTheSide, .regular, .compact),
        // Its controls sit along one edge, so the space left is not symmetrical.
        .init("duo-fechado", 678, 466, safeArea: UIEdgeInsets(top: 0, left: 0, bottom: 21, right: 84), .compact, .compact),
        .init("duo-aberto", 669, 951, safeArea: UIEdgeInsets(top: 32, left: 0, bottom: 21, right: 0), .regular, .regular),
        .init("duo-aberto-deitado", 951, 669, safeArea: UIEdgeInsets(top: 0, left: 0, bottom: 21, right: 84), .regular, .regular),
        .init("ipad-mini", 744, 1133, safeArea: padBars, .regular, .regular),
        .init("ipad-13", 1032, 1376, safeArea: padBars, .regular, .regular),
        .init("ipad-13-deitado", 1376, 1032, safeArea: padBars, .regular, .regular),
        .init("ipad-janela-estreita", 375, 1000, safeArea: padBars, .compact, .regular),
    ]

    /// The sizes App Store Connect asks for.
    static let storePhone = ScreenSize("iphone-6.9", 440, 956, safeArea: island, .compact, .regular, scale: 3)
    static let storePad = ScreenSize("ipad-13", 1032, 1376, safeArea: padBars, .regular, .regular, scale: 2)

    func withText(_ textSize: UIContentSizeCategory) -> ScreenSize {
        var copy = self
        copy.textSize = textSize
        return copy
    }
}

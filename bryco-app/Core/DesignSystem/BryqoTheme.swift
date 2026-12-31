import SwiftUI

/// The Android theme's colours, spacing and radii. Dark only: the valley is always at night.
///
/// Text sizes are the system's own styles, which match Android's: `largeTitle` 34, `title` 28,
/// `title2` 22, `title3` 20, `headline` and `body` 17, `subheadline` 15, `footnote` 13.
///
/// Colours are resolved by SwiftUI off the main thread, so nothing here is MainActor-isolated.
nonisolated enum BryqoTheme {
    static let background = Color(hex: 0x101411)
    static let surface = Color(hex: 0x1C211D)
    static let elevatedSurface = Color(hex: 0x262B27)
    static let border = Color(hex: 0x2E352F)

    /// Green belongs to the main action of each screen. Progress is water: `river`.
    static let primary = Color(hex: 0x90D6A1)
    static let onPrimary = Color(hex: 0x0E2A17)
    static let primaryShadow = Color(hex: 0x1A6136)

    static let river = Color(hex: 0x58A6FF)
    static let wood = Color(hex: 0xB08258)
    static let coral = Color(hex: 0xFF6B4A)   // Sequência (fogo) e corações
    static let stone = Color(hex: 0x8A9099)
    static let sun = Color(hex: 0xF5B83D)     // XP, meta e lição atual

    static let success = Color(hex: 0x90D6A1)
    static let warning = Color(hex: 0xFFB545)
    static let error = Color(hex: 0xEF5350)

    static let textPrimary = Color(hex: 0xE6EAE7)
    static let textSecondary = Color(hex: 0x9BA39D)

    /// The answer options, at rest and chosen.
    static let option = Color(hex: 0x181D19)
    static let optionBorder = Color(hex: 0x313631)
    static let optionSelected = Color(hex: 0x2D3C31)
    static let optionIcon = Color(hex: 0xAAB3A9)
    /// What is still to be done, in bars and segments.
    static let track = Color(hex: 0x313631)

    enum Spacing {
        static let xs: CGFloat = 4
        static let sm: CGFloat = 8
        static let md: CGFloat = 12
        static let lg: CGFloat = 16
        static let xl: CGFloat = 20
        static let xxl: CGFloat = 28
        static let xxxl: CGFloat = 40
    }

    enum Layout {
        /// Widest a column of text and cards gets. On iPhone the screen is narrower, so it
        /// changes nothing; on iPad it keeps lines short enough to read and buttons in reach.
        static let readableWidth: CGFloat = 640
    }

    enum Radius {
        static let card: CGFloat = 20
        static let button: CGFloat = 18
        static let input: CGFloat = 16
    }
}

nonisolated extension Color {
    init(hex: UInt, alpha: Double = 1) {
        self.init(
            .sRGB,
            red: Double((hex >> 16) & 0xff) / 255,
            green: Double((hex >> 8) & 0xff) / 255,
            blue: Double(hex & 0xff) / 255,
            opacity: alpha
        )
    }

    /// A darker version of the color, for the edge of the raised buttons.
    var shadowed: Color { mix(with: .black, by: 0.28, in: .device) }
}

import BryqoDomain
import SwiftUI

enum BryqoTab: String, CaseIterable, Identifiable {
    case valley = "Vale"
    case learn = "Aprender"
    case backpack = "Mochila"
    case achievements = "Conquistas"
    case profile = "Perfil"

    var id: String { rawValue }

    /// Brix's own face marks his valley, in full color; the other tabs take the bar's tint.
    var icon: Image {
        switch self {
        case .valley:
            return Image(.brixCabeca).renderingMode(.original)
        case .learn:
            return Image(systemName: "map.fill")
        case .backpack:
            return Image(systemName: "backpack.fill")
        case .achievements:
            return Image(systemName: "rosette")
        case .profile:
            return Image(systemName: "person.crop.circle")
        }
    }
}

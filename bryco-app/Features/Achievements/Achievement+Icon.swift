import BryqoDomain

extension Achievement {
    /// The SF Symbol shown on the badge.
    var icon: String {
        switch id {
        case "first_lesson": "checkmark.seal.fill"
        case "streak_3": "bolt.fill"
        case "streak_7": "flame.fill"
        case "lessons_5": "hammer.fill"
        case "lessons_10": "figure.run"
        case "xp_100": "star.fill"
        case "xp_500": "star.circle.fill"
        case "perfect": "crown.fill"
        case "materials_5": "backpack.fill"
        default: "rosette"
        }
    }
}

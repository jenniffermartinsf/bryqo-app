/// The current level, from the total XP.
public struct Level: Equatable, Sendable {
    public static let thresholds = [0, 100, 250, 500, 1000, 2000, 3500, 5000, 7500, 10000]

    public let number: Int
    public let name: String
    public let xpForLevel: Int
    public let xpForNextLevel: Int
    /// From 0 to 1, toward the next level.
    public let progress: Double

    public init(xp: Int) {
        number = (Self.thresholds.lastIndex { xp >= $0 } ?? 0) + 1
        xpForLevel = Self.thresholds[number - 1]
        xpForNextLevel = number < Self.thresholds.count ? Self.thresholds[number] : Self.thresholds.last!
        let total = xpForNextLevel - xpForLevel
        progress = total > 0 ? min(1, Double(xp - xpForLevel) / Double(total)) : 1
        name = switch number {
        case 1: "Aprendiz"
        case 2: "Estudante"
        case 3: "Desenvolvedor"
        case 4: "Arquiteto"
        default: "Engenheiro"
        }
    }
}

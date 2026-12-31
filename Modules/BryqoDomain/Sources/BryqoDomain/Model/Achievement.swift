public struct Achievement: Identifiable, Equatable, Sendable {
    public enum Rarity: Sendable { case common, rare, epic }

    public let id: String
    public let title: String
    public let description: String
    public let rarity: Rarity

    public static let all: [Achievement] = [
        Achievement(id: "first_lesson", title: "Primeiro Bloco", description: "Conclua sua primeira lição.", rarity: .common),
        Achievement(id: "streak_3", title: "Em Ritmo", description: "3 dias consecutivos de estudo.", rarity: .common),
        Achievement(id: "streak_7", title: "Semana Sólida", description: "7 dias consecutivos de estudo.", rarity: .rare),
        Achievement(id: "lessons_5", title: "Construtor", description: "Conclua 5 lições no total.", rarity: .common),
        Achievement(id: "lessons_10", title: "Maratonista", description: "Conclua 10 lições no total.", rarity: .rare),
        Achievement(id: "xp_100", title: "Centenário", description: "Acumule 100 pontos de XP.", rarity: .common),
        Achievement(id: "xp_500", title: "Mestre da XP", description: "Acumule 500 pontos de XP.", rarity: .rare),
        Achievement(id: "perfect", title: "Impecável", description: "Conclua uma lição sem nenhum erro.", rarity: .epic),
        Achievement(id: "materials_5", title: "Mochila Cheia", description: "Colecione 5 materiais no total.", rarity: .common),
        Achievement(id: "level_3", title: "Nível 3", description: "Alcance o nível 3.", rarity: .rare),
    ]
}

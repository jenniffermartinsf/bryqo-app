import BryqoDomain

/// Older versions stored the text on screen instead of its code. Anything unknown stays as it is.
nonisolated enum LegacyOnboardingChoice {
    static func experience(_ stored: String) -> String {
        let experience: Experience? = switch stored {
        case "Nunca programei", "Iniciante": .neverCoded
        case "Estou aprendendo": .learning
        case "Sei o básico": .knowsBasics
        case "Trabalho com dev": .worksInTech
        default: nil
        }
        return experience?.rawValue ?? stored
    }

    static func goal(_ stored: String) -> String {
        let goal: LearningGoal? = switch stored {
        case "Construir uma base sólida", "Construir uma base": .solidFoundation
        case "Me preparar para entrevistas": .interviews
        case "Preencher lacunas": .fillGaps
        case "Revisar fundamentos": .reviewFundamentals
        default: nil
        }
        return goal?.rawValue ?? stored
    }
}

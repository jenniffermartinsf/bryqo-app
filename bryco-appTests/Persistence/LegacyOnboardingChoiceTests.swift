import BryqoDomain
import Testing
@testable import bryco_app

@MainActor
@Suite("Old onboarding texts")
struct LegacyOnboardingChoiceTests {

    @Test("The experience text becomes its code", arguments: [
        ("Nunca programei", Experience.neverCoded), ("Iniciante", .neverCoded), ("Estou aprendendo", .learning),
        ("Sei o básico", .knowsBasics), ("Trabalho com dev", .worksInTech), ("learning", .learning),
    ])
    func experience(stored: String, expected: Experience) {
        #expect(LegacyOnboardingChoice.experience(stored) == expected.rawValue)
    }

    @Test("The goal text becomes its code", arguments: [
        ("Construir uma base sólida", LearningGoal.solidFoundation), ("Construir uma base", .solidFoundation),
        ("Me preparar para entrevistas", .interviews), ("Preencher lacunas", .fillGaps),
        ("Revisar fundamentos", .reviewFundamentals), ("fill_gaps", .fillGaps),
    ])
    func goal(stored: String, expected: LearningGoal) {
        #expect(LegacyOnboardingChoice.goal(stored) == expected.rawValue)
    }

    @Test("Anything unknown stays as it is")
    func unknown() {
        #expect(LegacyOnboardingChoice.experience("???") == "???")
        #expect(LegacyOnboardingChoice.goal("") == "")
    }
}

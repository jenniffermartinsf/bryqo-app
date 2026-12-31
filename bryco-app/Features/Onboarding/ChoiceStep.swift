import BryqoDomain
import SwiftUI

/// What an option of the onboarding shows.
protocol OnboardingChoice: CaseIterable, Hashable {
    var icon: String { get }
    var title: String { get }
    var detail: String? { get }
}

/// One question with one answer: level, goal and what held the person back.
struct ChoiceStep<Choice: OnboardingChoice>: View {
    let title: String
    @Binding var selection: Choice?

    private let tints = [BryqoTheme.primary, BryqoTheme.river, BryqoTheme.sun, BryqoTheme.coral]

    var body: some View {
        OnboardingStepBody {
            OnboardingTitle(text: title)
            VStack(spacing: 0) {
                BryqoDivider()
                ForEach(Array(Choice.allCases.enumerated()), id: \.element) { index, choice in
                    let isSelected = choice == selection
                    OnboardingOption(isSelected: isSelected) { selection = choice } content: {
                        OnboardingIcon(systemName: choice.icon, tint: tints[index % tints.count])
                        OnboardingOptionText(title: choice.title, description: choice.detail)
                        Image(systemName: "checkmark.circle.fill")
                            .font(.title3)
                            .foregroundStyle(BryqoTheme.primary)
                            .opacity(isSelected ? 1 : 0)
                            .accessibilityHidden(true)
                    }
                }
            }
            .padding(.top, BryqoTheme.Spacing.xl)
        }
    }
}

extension Experience: OnboardingChoice {
    var icon: String {
        switch self {
        case .neverCoded: "leaf.fill"
        case .learning: "book.fill"
        case .knowsBasics: "terminal.fill"
        case .worksInTech: "briefcase.fill"
        }
    }

    var title: String {
        switch self {
        case .neverCoded: "Nunca programei"
        case .learning: "Estou aprendendo"
        case .knowsBasics: "Sei o básico"
        case .worksInTech: "Trabalho com dev"
        }
    }

    var detail: String? {
        switch self {
        case .neverCoded: "Começando do zero, do jeito certo"
        case .learning: "Já vi algo, mas quero uma base sólida"
        case .knowsBasics: "Quero preencher lacunas e aprofundar"
        case .worksInTech: "Revisando fundamentos"
        }
    }
}

extension LearningGoal: OnboardingChoice {
    var icon: String {
        switch self {
        case .solidFoundation: "building.columns.fill"
        case .interviews: "target"
        case .fillGaps: "magnifyingglass"
        case .reviewFundamentals: "arrow.triangle.2.circlepath"
        }
    }

    var title: String {
        switch self {
        case .solidFoundation: "Construir uma base sólida"
        case .interviews: "Preparar para entrevistas"
        case .fillGaps: "Preencher lacunas"
        case .reviewFundamentals: "Revisar fundamentos"
        }
    }

    var detail: String? {
        switch self {
        case .solidFoundation: "Aprender do zero de forma consistente"
        case .interviews: "Algoritmos, lógica e estruturas de dados"
        case .fillGaps: "Reforçar conceitos que ficaram soltos"
        case .reviewFundamentals: "Consolidar o que já sei"
        }
    }
}

extension LearningObstacle: OnboardingChoice {
    var icon: String {
        switch self {
        case .cantDoAlone: "puzzlepiece.fill"
        case .keepsStopping: "pause.circle.fill"
        case .forgets: "icloud.slash.fill"
        case .notStarted: "flag.fill"
        }
    }

    var title: String {
        switch self {
        case .cantDoAlone: "Entendo na aula, mas não consigo fazer sozinho"
        case .keepsStopping: "Começo e acabo parando"
        case .forgets: "Esqueço o que aprendi"
        case .notStarted: "Ainda não comecei"
        }
    }

    var detail: String? { nil }
}

#Preview {
    @Previewable @State var goal: LearningGoal? = .interviews
    BryqoScreen { ChoiceStep(title: "Qual é o seu objetivo?", selection: $goal) }
}

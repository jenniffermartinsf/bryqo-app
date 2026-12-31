import BryqoDomain
import SwiftUI

struct DailyGoalStep: View {
    @Binding var selection: DailyGoal

    var body: some View {
        OnboardingStepBody {
            OnboardingTitle(text: "Quanto tempo por dia cabe na sua rotina?")
            OnboardingDescription(text: "Melhor pouco todo dia do que muito de vez em quando.")

            VStack(spacing: 0) {
                BryqoDivider()
                ForEach(DailyGoal.allCases, id: \.self) { goal in
                    let isSelected = goal == selection
                    OnboardingOption(isSelected: isSelected) { selection = goal } content: {
                        OnboardingOptionText(title: goal.title, description: detail(of: goal))
                        Text("\(goal.minutes) min")
                            .font(.headline.monospaced())
                            .foregroundStyle(isSelected ? BryqoTheme.primary : BryqoTheme.textSecondary)
                            .fixedSize()
                    }
                }
            }
            .padding(.top, BryqoTheme.Spacing.xl)
        }
    }

    private func detail(of goal: DailyGoal) -> String {
        switch goal {
        case .casual: "Aprendo quando tenho tempo"
        case .regular: "Um hábito leve todo dia"
        case .serious: "Comprometido com o progresso"
        case .intense: "Foco total no aprendizado"
        }
    }
}

#Preview {
    @Previewable @State var goal = DailyGoal.regular
    BryqoScreen { DailyGoalStep(selection: $goal) }
}

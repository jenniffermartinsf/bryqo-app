import BryqoDomain
import SwiftUI

struct DailyGoalStep: View {
    @Binding var selection: DailyGoal

    var body: some View {
        OnboardingStepBody {
            OnboardingTitle(text: "Quanto tempo por dia cabe na sua rotina?")
            OnboardingDescription(text: "Melhor pouco todo dia do que muito de vez em quando.")

            VStack(spacing: BryqoTheme.Spacing.md) {
                ForEach(DailyGoal.allCases, id: \.self) { goal in
                    let isSelected = goal == selection
                    OnboardingOption(isSelected: isSelected) { selection = goal } content: {
                        OnboardingOptionText(title: goal.title, description: detail(of: goal))
                        Text("\(goal.minutes) min")
                            .font(.footnote.monospacedDigit().bold())
                            .foregroundStyle(isSelected ? BryqoTheme.background : BryqoTheme.textSecondary)
                            .fixedSize()
                            .padding(.horizontal, 10)
                            .padding(.vertical, 4)
                            .background(isSelected ? BryqoTheme.river : BryqoTheme.elevatedSurface, in: .capsule)
                    }
                }
            }
            .padding(.top, BryqoTheme.Spacing.lg)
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

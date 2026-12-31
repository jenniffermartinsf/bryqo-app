import BryqoDomain
import SwiftUI

/// The plan, in numbers the person can check: their goal, the size of the track and the focus.
struct PlanStep: View {
    let flow: OnboardingFlow
    /// `nil` when the catalog isn't available: the date is left out.
    let plan: OnboardingPlan?

    var body: some View {
        OnboardingStepBody {
            OnboardingTitle(text: "\(DisplayName.sanitize(flow.name)), este é o seu plano.")

            VStack(alignment: .leading, spacing: BryqoTheme.Spacing.xl) {
                row("timer", "\(flow.dailyGoal.minutes) minutos por dia", "Lição nova e treino.")
                if let plan {
                    row(
                        "calendar", "Base completa por volta de \(plan.finishText)",
                        plan.lessonCount == 1 ? "1 lição, no seu ritmo." : "\(plan.lessonCount) lições, no seu ritmo."
                    )
                }
                row(
                    "target", focus,
                    flow.experience?.opensAllUnits == true
                        ? "Todas as unidades abertas: comece pela que quiser."
                        : "Uma lição de cada vez, da primeira à última."
                )
            }
            .onboardingCard()
            .padding(.top, 24)
        }
    }

    private var focus: String {
        switch flow.goal {
        case .solidFoundation, nil: "Foco em uma base completa"
        case .interviews: "Foco em algoritmos e estruturas de dados"
        case .fillGaps: "Foco no que você mais erra"
        case .reviewFundamentals: "Foco em trazer tudo de volta"
        }
    }

    private func row(_ icon: String, _ title: String, _ detail: String) -> some View {
        BryqoAdaptiveStack(verticalAlignment: .top, spacing: BryqoTheme.Spacing.lg) {
            OnboardingIcon(systemName: icon)
            OnboardingOptionText(title: title, description: detail)
        }
        .accessibilityElement(children: .combine)
    }
}

#Preview {
    BryqoScreen {
        PlanStep(
            flow: OnboardingFlow(),
            plan: OnboardingPlan(lessonCount: 47, finishDate: CalendarDay(year: 2027, month: 1, day: 18)!)
        )
    }
}

import BryqoDomain
import SwiftUI

/// The plan, in numbers the person can check: their goal, the size of the track and the focus.
struct PlanStep: View {
    let flow: OnboardingFlow
    /// `nil` when the catalog isn't available: the date is left out.
    let plan: OnboardingPlan?

    var body: some View {
        OnboardingStepBody(alignment: .center) {
            VStack(spacing: 10) {
                BrixAvatar(mood: .happy, size: 132)
                OnboardingTitle(text: "Tudo pronto, \(DisplayName.sanitize(flow.name))!")
                Text("Seu vale já está preparado para você construir um conceito por dia.")
                    .font(.body)
                    .foregroundStyle(OnboardingPalette.body)
                    .fixedSize(horizontal: false, vertical: true)
            }
            .multilineTextAlignment(.center)

            VStack(spacing: 0) {
                BryqoDivider()
                row("Meta diária", "\(flow.dailyGoal.title), \(flow.dailyGoal.minutes) min por dia", "+\(flow.dailyGoal.xp) XP")
                if let plan {
                    row(
                        "Base completa por volta de", plan.finishText,
                        plan.lessonCount == 1 ? "1 lição" : "\(plan.lessonCount) lições"
                    )
                }
                row("Seu foco", focus)
            }
            .padding(.top, 24)
        }
    }

    private var focus: String {
        switch flow.goal {
        case .solidFoundation, nil: "Uma base completa"
        case .interviews: "Algoritmos e estruturas de dados"
        case .fillGaps: "O que você mais erra"
        case .reviewFundamentals: "Trazer tudo de volta"
        }
    }

    private func row(_ label: String, _ value: String, _ number: String? = nil) -> some View {
        VStack(spacing: 0) {
            BryqoAdaptiveStack(spacing: BryqoTheme.Spacing.md) {
                VStack(alignment: .leading, spacing: 2) {
                    Text(label)
                        .font(.footnote.weight(.semibold))
                        .foregroundStyle(BryqoTheme.textSecondary)
                    Text(value)
                        .font(.headline)
                        .foregroundStyle(BryqoTheme.textPrimary)
                }
                .fixedSize(horizontal: false, vertical: true)
                .frame(maxWidth: .infinity, alignment: .leading)
                if let number {
                    Text(number)
                        .font(.title2.bold().monospacedDigit())
                        .foregroundStyle(BryqoTheme.primary)
                        .fixedSize()
                }
            }
            .padding(.vertical, 14)
            .accessibilityElement(children: .combine)
            BryqoDivider()
        }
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

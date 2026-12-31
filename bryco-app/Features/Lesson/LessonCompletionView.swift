import SwiftUI

struct LessonCompletionView: View {
    let xpEarned: Int
    let correctCount: Int
    let questionCount: Int
    let onContinue: () -> Void

    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @State private var isVisible = false

    var body: some View {
        VStack(spacing: 0) {
            GeometryReader { geometry in
                ScrollView {
                    VStack(spacing: BryqoTheme.Spacing.lg) {
                        BrixAvatar(mood: .happy, size: 160)
                            .scaleEffect(isVisible || reduceMotion ? 1 : 0.4)
                        Text("Lição concluída!")
                            .font(.title.bold())
                            .foregroundStyle(BryqoTheme.textPrimary)
                            .accessibilityAddTraits(.isHeader)
                        if xpEarned > 0 {
                            Text("+\(xpEarned) XP")
                                .font(.largeTitle.bold().monospacedDigit())
                                .foregroundStyle(BryqoTheme.sun)
                        }
                        if questionCount > 0 {
                            Text("\(correctCount) de \(questionCount) \(questionCount == 1 ? "exercício certo" : "exercícios certos")")
                                .font(.body)
                                .foregroundStyle(BryqoTheme.textSecondary)
                        }
                    }
                    .multilineTextAlignment(.center)
                    .padding(BryqoTheme.Spacing.xl)
                    .frame(maxWidth: .infinity, minHeight: geometry.size.height)
                }
                .scrollBounceBehavior(.basedOnSize)
            }
            BryqoPrimaryButton(title: "Voltar para a trilha", action: onContinue)
                .padding(BryqoTheme.Spacing.xl)
        }
        .overlay(alignment: .top) { ConfettiView() }
        .sensoryFeedback(.success, trigger: isVisible)
        .onAppear {
            withAnimation(reduceMotion ? nil : .spring(response: 0.5, dampingFraction: 0.5)) { isVisible = true }
        }
    }
}

#Preview {
    LessonCompletionView(xpEarned: 15, correctCount: 3, questionCount: 3) {}
        .background(BryqoTheme.background)
}

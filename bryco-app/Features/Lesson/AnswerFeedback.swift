import SwiftUI

/// What appears under a checked answer: Brix's reaction, the explanation and the way forward.
struct AnswerFeedback: View {
    let isCorrect: Bool
    let explanation: String
    let buttonTitle: String
    let onContinue: () -> Void

    private var tint: Color { isCorrect ? BryqoTheme.success : BryqoTheme.error }

    var body: some View {
        VStack(alignment: .leading, spacing: BryqoTheme.Spacing.lg) {
            // Long explanations at large text sizes scroll instead of pushing the question away.
            ViewThatFits(in: .vertical) {
                message
                ScrollView { message }.frame(maxHeight: 280)
            }
            BryqoPrimaryButton(title: buttonTitle, state: isCorrect ? .success : .error, action: onContinue)
        }
        .padding(BryqoTheme.Spacing.xl)
        .background {
            BryqoTheme.background
                .overlay(tint.opacity(0.08))
                .overlay(alignment: .top) { tint.frame(height: 2) }
                .ignoresSafeArea()
        }
        .onAppear {
            AccessibilityNotification.Announcement("\(title) \(explanation)").post()
        }
    }

    private var title: String { isCorrect ? "Correto!" : "Ops! Quase lá." }

    private var message: some View {
        BryqoAdaptiveStack(verticalAlignment: .top, spacing: BryqoTheme.Spacing.md) {
            BrixAvatar(mood: isCorrect ? .happy : .thinking, size: 52)
            VStack(alignment: .leading, spacing: BryqoTheme.Spacing.xs) {
                Text(title)
                    .font(.headline.bold())
                    .foregroundStyle(tint)
                Text(explanation)
                    .font(.subheadline)
                    .foregroundStyle(BryqoTheme.textPrimary)
                    .fixedSize(horizontal: false, vertical: true)
            }
        }
        .frame(maxWidth: .infinity, alignment: .leading)
    }
}

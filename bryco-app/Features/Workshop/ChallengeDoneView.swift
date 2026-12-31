import BryqoDomain
import SwiftUI

/// The code that works, why it works and the same thing in Python.
struct ChallengeDoneView: View {
    let result: ChallengeResult
    let onFinish: () -> Void

    @State private var showsPython = false
    @State private var cheers = 0

    var body: some View {
        VStack(spacing: 0) {
            ScrollView {
                VStack(alignment: .leading, spacing: BryqoTheme.Spacing.lg) {
                    LivingBrix(mood: result.outcome == .revealed ? .thinking : .happy, size: 132, hop: 0, cheers: cheers)
                        .frame(maxWidth: .infinity)
                        .padding(.top, BryqoTheme.Spacing.xxl)
                    BryqoTopicTitle(title: result.title)
                    if result.xp > 0 {
                        Text("+\(result.xp) XP")
                            .font(.title2.bold().monospacedDigit())
                            .foregroundStyle(BryqoTheme.sun)
                    }
                    if result.outcome != .solved {
                        Text("Você viu a solução hoje. Amanhã o desafio volta, valendo XP.")
                            .font(.subheadline)
                            .foregroundStyle(BryqoTheme.sun)
                    }
                    Text(result.challenge.explanation)
                        .font(.body)
                        .foregroundStyle(BryqoTheme.textPrimary)
                    if showsPython {
                        CodeSnippetView(snippet: CodeSnippet(code: result.challenge.python, language: .python))
                    } else {
                        CodeSnippetView(pseudocode: result.pseudocode)
                    }
                    BryqoTextButton(
                        title: showsPython ? "Ver em português" : "Ver em Python", tint: BryqoTheme.primary
                    ) { showsPython.toggle() }
                }
                .fixedSize(horizontal: false, vertical: true)
                .padding(.horizontal, BryqoTheme.Spacing.xl)
                .padding(.bottom, BryqoTheme.Spacing.lg)
                .bryqoReadableWidth()
            }
            .scrollBounceBehavior(.basedOnSize)
            BryqoPrimaryButton(title: "Concluir", action: onFinish)
                .padding(.horizontal, BryqoTheme.Spacing.xl)
                .padding(.vertical, BryqoTheme.Spacing.sm)
                .bryqoReadableWidth()
        }
        .sensoryFeedback(.success, trigger: cheers)
        .onAppear { if result.outcome != .revealed { cheers += 1 } }
    }
}

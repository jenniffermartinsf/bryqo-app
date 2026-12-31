import BryqoDomain
import SwiftUI

/// Why the code hasn't passed yet and, after a few tries, the way to a hint and to the solution.
struct RunResultPanel: View {
    let result: RunResult
    let challenge: Challenge
    let hint: String?
    let canSeeHint: Bool
    let canSeeSolution: Bool
    let onHint: () -> Void
    let onReveal: () -> Void

    private var tint: Color {
        if case .notReady = result { BryqoTheme.sun } else { BryqoTheme.error }
    }

    var body: some View {
        VStack(alignment: .leading, spacing: BryqoTheme.Spacing.sm) {
            VStack(alignment: .leading, spacing: BryqoTheme.Spacing.xs) {
                Text(title)
                    .font(.headline.bold())
                    .foregroundStyle(tint)
                if let problem { Text(problem.message) }
                ForEach(caseLines, id: \.self) { Text($0).font(.subheadline.monospaced()) }
            }
            .accessibilityElement(children: .combine)
            .accessibilityIdentifier("run-result")
            if let hint {
                Label(hint, systemImage: "lightbulb.fill")
                    .foregroundStyle(BryqoTheme.sun)
            }
            BryqoAdaptiveStack(spacing: BryqoTheme.Spacing.md) {
                if canSeeHint && hint == nil {
                    BryqoTextButton(title: "Ver uma dica", tint: BryqoTheme.sun, action: onHint)
                }
                if canSeeSolution {
                    BryqoTextButton(title: "Ver a solução", action: onReveal)
                }
            }
        }
        .font(.subheadline)
        .foregroundStyle(BryqoTheme.textPrimary)
        .fixedSize(horizontal: false, vertical: true)
        .frame(maxWidth: .infinity, alignment: .leading)
        .onChange(of: result, initial: true) {
            let message = [title, problem?.message].compactMap(\.self) + caseLines
            AccessibilityNotification.Announcement(message.joined(separator: " ")).post()
        }
    }

    private var title: String {
        switch result {
        case .passed: ""
        case .notReady: "Ainda não dá para executar"
        case .wrong: "O resultado não bateu"
        case .crashed(_, _, let line): "O código parou na linha \(line + 1)"
        }
    }

    private var problem: CodeProblem? {
        switch result {
        case .notReady(let problem, _), .crashed(_, let problem, _): problem
        case .passed, .wrong: nil
        }
    }

    private var caseLines: [String] {
        switch result {
        case .passed, .notReady: []
        case .wrong(let test, let actual):
            [
                "Entrada: \(challenge.function.call(with: test.arguments))",
                "Esperado: \(test.expected.formatted)",
                "Veio: \(actual == .nothing ? "nada (nenhum devolva foi executado)" : actual.formatted)",
            ]
        case .crashed(let test, _, _): ["Entrada: \(challenge.function.call(with: test.arguments))"]
        }
    }
}

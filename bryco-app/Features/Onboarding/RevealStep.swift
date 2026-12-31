import SwiftUI

/// The trick behind the game, with the numbers of the person's own match.
struct RevealStep: View {
    let demo: NumberGuess

    /// With fewer guesses than this there is nothing to see being halved.
    private static let guessesToExplain = 3

    private var isOwnGame: Bool { demo.attempts >= Self.guessesToExplain }

    var body: some View {
        OnboardingStepBody {
            OnboardingTitle(text: "Isso é um algoritmo: busca binária.")
            OnboardingDescription(
                text: "Cada palpite corta as opções pela metade. Entre 1\u{00A0}milhão de números, bastariam 20."
            )

            VStack(alignment: .leading, spacing: 10) {
                Text(isOwnGame ? "Números possíveis na sua partida" : "Números possíveis na partida mais longa")
                    .font(.headline)
                    .foregroundStyle(BryqoTheme.textPrimary)
                    .fixedSize(horizontal: false, vertical: true)
                    .frame(maxWidth: .infinity, alignment: .leading)
                let options = (isOwnGame ? demo : .longest).optionsPerGuess
                ForEach(options.indices, id: \.self) { index in
                    OptionsBar(guess: index + 1, count: options[index])
                }
            }
            .onboardingCard()
            .padding(.top, 24)
        }
    }
}

private struct OptionsBar: View {
    let guess: Int
    let count: Int

    @ScaledMetric(relativeTo: .subheadline) private var labelWidth: CGFloat = 32

    var body: some View {
        HStack(spacing: 12) {
            Text(verbatim: "\(count)")
                .font(.subheadline.monospacedDigit().weight(.medium))
                .foregroundStyle(BryqoTheme.textPrimary)
                .lineLimit(1)
                .frame(width: labelWidth, alignment: .trailing)
            GeometryReader { geometry in
                Capsule()
                    .fill(guess == 1 ? BryqoTheme.river.opacity(0.5) : BryqoTheme.river)
                    .frame(width: max(10, geometry.size.width * CGFloat(count) / CGFloat(NumberGuess.numbers.count)))
            }
            .frame(height: 14)
        }
        .accessibilityElement(children: .ignore)
        .accessibilityLabel(count == 1 ? "Palpite \(guess): 1 possível" : "Palpite \(guess): \(count) possíveis")
    }
}

#Preview {
    BryqoScreen { RevealStep(demo: .longest) }
}

import BryqoDomain
import SwiftUI

/// Brix answers what held the person back.
struct AnswerStep: View {
    let obstacle: LearningObstacle

    var body: some View {
        OnboardingStepBody(alignment: .center) {
            BrixAvatar(mood: .happy, size: 141)
                .frame(width: 172, height: 172)
                .background(BryqoTheme.optionSelected, in: .circle)
                .overlay { Circle().strokeBorder(PromiseColors.ring, lineWidth: 2) }
                .padding(.bottom, 28)
            OnboardingTitle(text: title)
            Text(message)
                .font(.body)
                .foregroundStyle(PromiseColors.body)
                .fixedSize(horizontal: false, vertical: true)
                .padding(.top, 12)
        }
        .multilineTextAlignment(.center)
    }

    private var title: String {
        switch obstacle {
        case .cantDoAlone: "Ver não é fazer."
        case .keepsStopping: "Curso longo cansa."
        case .forgets: "Esquecer é normal."
        case .notStarted: "Melhor assim."
        }
    }

    private var message: String {
        switch obstacle {
        case .cantDoAlone: "Aqui você monta o código, executa e descobre na hora se funciona."
        case .keepsStopping: "Seu treino cabe em poucos minutos, e o Brix guarda onde você parou."
        case .forgets: "O Bryqo traz cada conceito de volta pouco antes de ele sumir."
        case .notStarted: "Você começa pela base, sem precisar saber nada antes."
        }
    }
}

#Preview {
    BryqoScreen { AnswerStep(obstacle: .forgets) }
}

import BryqoDomain
import SwiftUI

/// The way into the daily training, the same in Vale and Aprender. Hidden while the lessons done have
/// no questions; before the first lesson, it only says when training starts.
struct TrainingRow: View {
    let status: TrainingStatus

    var body: some View {
        switch status {
        case .unavailable:
            EmptyView()
        case .needsLesson:
            row(title: "Treino do dia", detail: "Começa depois da primeira lição.", mood: .neutral) {
                Image(systemName: "lock.fill").foregroundStyle(BryqoTheme.stone)
            }
            .accessibilityElement(children: .combine)
        case .ready(let completedToday):
            NavigationLink(value: LearnRoute.training) {
                if completedToday > 0 {
                    row(title: "Treino de hoje feito", detail: "Sua sequência está garantida. Quer treinar mais?", mood: .happy) {
                        Image(systemName: "checkmark.circle.fill").foregroundStyle(BryqoTheme.success)
                    }
                } else {
                    row(title: "Treino do dia", detail: "Uma prática rápida do que você já aprendeu.", mood: .thinking) {
                        Image(systemName: "play.circle.fill").foregroundStyle(BryqoTheme.primary)
                    }
                }
            }
            .buttonStyle(PressScaleButtonStyle())
        }
    }

    private func row(title: String, detail: String, mood: BrixMood, @ViewBuilder icon: () -> some View) -> some View {
        HStack(spacing: BryqoTheme.Spacing.md) {
            BrixAvatar(mood: mood, size: 56)
            BryqoRow(title: title, detail: detail) {
                icon()
                    .font(.title2)
                    .accessibilityHidden(true)
            }
        }
        .contentShape(.rect)
    }
}

import BryqoDomain
import SwiftUI

/// Tapping a lesson with no hearts left: when the next one comes back.
struct NoHeartsSheet: View {
    let appState: BryqoAppState

    @Environment(\.dismiss) private var dismiss
    @State private var height: CGFloat = 420

    var body: some View {
        ScrollView {
            NoHeartsContent(
                appState: appState,
                message: "Eles voltam com o tempo: um a cada 30 minutos.",
                buttonTitle: "Entendi"
            ) { dismiss() }
            .padding(BryqoTheme.Spacing.xxl)
            .onGeometryChange(for: CGFloat.self) { $0.size.height } action: { height = $0 }
        }
        .scrollBounceBehavior(.basedOnSize)
        .presentationBackground(BryqoTheme.surface)
        .presentationDetents([.height(height)])
        .presentationDragIndicator(.visible)
        // Nothing left to wait for.
        .onChange(of: appState.progress.hearts) { if $1 > 0 { dismiss() } }
    }
}

/// The last heart went in the middle of a lesson: it stops here.
struct NoHeartsOverlay: View {
    let appState: BryqoAppState
    let onLeave: () -> Void

    var body: some View {
        ZStack {
            Color.black.opacity(0.7).ignoresSafeArea()
            ViewThatFits(in: .vertical) {
                card
                ScrollView { card }
            }
            .padding(BryqoTheme.Spacing.xl)
            .bryqoReadableWidth()
        }
        .accessibilityAddTraits(.isModal)
    }

    private var card: some View {
        NoHeartsContent(
            appState: appState,
            message: "Você ficou sem corações nesta lição. Eles voltam com o tempo: um a cada 30 minutos.",
            buttonTitle: "SAIR DA LIÇÃO",
            action: onLeave
        )
        .bryqoCard(padding: BryqoTheme.Spacing.xxl)
    }
}

private struct NoHeartsContent: View {
    let appState: BryqoAppState
    let message: String
    let buttonTitle: String
    let action: () -> Void

    var body: some View {
        VStack(spacing: BryqoTheme.Spacing.xl) {
            BrixAvatar(mood: .sad, size: 96)
            VStack(spacing: BryqoTheme.Spacing.sm) {
                Text("Sem corações!")
                    .font(.title2.bold())
                    .foregroundStyle(BryqoTheme.textPrimary)
                    .accessibilityAddTraits(.isHeader)
                Text(message)
                    .font(.body)
                    .foregroundStyle(BryqoTheme.textSecondary)
                    .fixedSize(horizontal: false, vertical: true)
            }
            if let nextHeartAt = appState.nextHeartAt {
                VStack(spacing: 0) {
                    Text(timerInterval: Date.now...max(nextHeartAt, .now), countsDown: true)
                        .font(.largeTitle.bold().monospacedDigit())
                        .foregroundStyle(BryqoTheme.sun)
                    Text("para o próximo coração")
                        .font(.footnote.weight(.semibold))
                        .foregroundStyle(BryqoTheme.textSecondary)
                }
                .accessibilityElement(children: .combine)
            }
            BryqoPrimaryButton(title: buttonTitle, action: action)
        }
        .multilineTextAlignment(.center)
        .frame(maxWidth: .infinity)
        .task(id: appState.nextHeartAt) {
            guard let nextHeartAt = appState.nextHeartAt else { return }
            try? await Task.sleep(for: .seconds(max(0, nextHeartAt.timeIntervalSinceNow) + 0.5))
            guard !Task.isCancelled else { return }
            appState.applyHeartRegeneration()
        }
    }
}

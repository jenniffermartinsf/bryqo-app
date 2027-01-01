import SwiftUI

/// Offered once, after a lesson: now there is a streak to keep, so the reminder has a reason.
struct ReminderOfferSheet: View {
    let streakDays: Int
    let onAccept: () -> Void

    @Environment(\.dismiss) private var dismiss
    @State private var height: CGFloat = 420

    var body: some View {
        ScrollView {
            VStack(spacing: BryqoTheme.Spacing.xl) {
                BrixAvatar(mood: .happy, size: 96)
                VStack(spacing: BryqoTheme.Spacing.sm) {
                    Text("Quer que o Brix te lembre?")
                        .font(.title2.bold())
                        .foregroundStyle(BryqoTheme.textPrimary)
                        .accessibilityAddTraits(.isHeader)
                    Text(message)
                        .font(.body)
                        .foregroundStyle(BryqoTheme.textSecondary)
                }
                .fixedSize(horizontal: false, vertical: true)
                VStack(spacing: BryqoTheme.Spacing.xs) {
                    BryqoPrimaryButton(title: "Quero o lembrete") {
                        onAccept()
                        dismiss()
                    }
                    BryqoTextButton(title: "Agora não") { dismiss() }
                }
            }
            .multilineTextAlignment(.center)
            .padding(BryqoTheme.Spacing.xxl)
            .bryqoReadableWidth()
            .onGeometryChange(for: CGFloat.self) { $0.size.height } action: { height = $0 }
        }
        .scrollBounceBehavior(.basedOnSize)
        .presentationBackground(BryqoTheme.surface)
        .presentationDetents([.height(height)])
        .presentationDragIndicator(.visible)
    }

    private var message: String {
        let streak = streakDays == 1 ? "Sua sequência começou hoje." : "Você já tem \(streakDays) dias seguidos."
        return "\(streak) Às 19h, ele avisa só se você ainda não tiver estudado."
    }
}

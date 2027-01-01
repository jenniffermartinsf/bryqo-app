import BryqoDomain
import SwiftUI

/// There is a newer version on the App Store. It never blocks the app: studying can go on without it.
struct AppUpdateSheet: View {
    let release: StoreRelease

    @Environment(\.dismiss) private var dismiss
    @Environment(\.openURL) private var openURL
    @State private var height: CGFloat = 420

    var body: some View {
        ScrollView {
            VStack(spacing: BryqoTheme.Spacing.xl) {
                BrixAvatar(mood: .happy, size: 96)
                VStack(spacing: BryqoTheme.Spacing.sm) {
                    Text(verbatim: "bryqo.atualizar()")
                        .font(.footnote.monospaced())
                        .foregroundStyle(BryqoTheme.primary)
                        .padding(.horizontal, BryqoTheme.Spacing.md)
                        .padding(.vertical, 6)
                        .background(BryqoTheme.elevatedSurface, in: .capsule)
                        .overlay { Capsule().strokeBorder(BryqoTheme.border) }
                        .accessibilityHidden(true)
                    Text("Tem versão nova do Bryqo")
                        .font(.title2.bold())
                        .foregroundStyle(BryqoTheme.textPrimary)
                        .accessibilityAddTraits(.isHeader)
                    Text("Atualize agora para receber as melhorias e correções mais recentes. Seu progresso continua salvo.")
                        .font(.body)
                        .foregroundStyle(BryqoTheme.textSecondary)
                }
                .fixedSize(horizontal: false, vertical: true)
                VStack(spacing: BryqoTheme.Spacing.xs) {
                    BryqoPrimaryButton(title: "Atualizar agora") {
                        openURL(release.storeURL)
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
}

/// Shows the offer as soon as nothing else is happening: never over the splash, a lesson or a celebration.
/// Only the sign-in and the tabs use it, so the onboarding and the purchase are never interrupted.
private struct AppUpdateOffer: ViewModifier {
    let update: AppUpdateModel
    let isBusy: Bool

    @Environment(\.isSplashShown) private var isSplashShown
    @State private var isPresented = false

    func body(content: Content) -> some View {
        content
            .onChange(of: update.offer != nil && !isBusy && !isSplashShown, initial: true) { _, canShow in
                if canShow { isPresented = true }
            }
            .sheet(isPresented: $isPresented, onDismiss: update.wasAnswered) {
                if let release = update.offer { AppUpdateSheet(release: release) }
            }
    }
}

extension View {
    func offersAppUpdate(_ update: AppUpdateModel, isBusy: Bool) -> some View {
        modifier(AppUpdateOffer(update: update, isBusy: isBusy))
    }
}

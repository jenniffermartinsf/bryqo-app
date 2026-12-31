import SwiftUI

/// "Continuar com Google" or "Continuar com Apple", with its loading state and the
/// "Último usado" badge on the top edge.
struct EntryProviderButton: View {
    let provider: AccountProvider
    let isLoading: Bool
    let isLastUsed: Bool
    let action: () -> Void

    @ScaledMetric(relativeTo: .headline) private var iconSize = 20.0

    var body: some View {
        Button(action: action) {
            HStack(spacing: BryqoTheme.Spacing.md) {
                Group {
                    if isLoading {
                        ProgressView().tint(provider == .google ? EntryPalette.onLeaf : EntryPalette.text)
                    } else {
                        logo
                    }
                }
                .frame(width: iconSize, height: iconSize)
                .accessibilityHidden(true)

                Text(isLoading ? "Entrando…" : title)
            }
        }
        .buttonStyle(EntryButtonStyle(kind: provider == .google ? .primary : .secondary))
        .overlay(alignment: .topTrailing) {
            if isLastUsed {
                LastUsedBadge()
                    .fixedSize()
                    .frame(height: 0)   // centers the badge on the button's top edge
                    .padding(.trailing, BryqoTheme.Spacing.md)
                    .accessibilityHidden(true)
            }
        }
        .accessibilityHint(isLastUsed ? "Último usado" : "")
    }

    private var title: String {
        switch provider {
        case .google: "Continuar com Google"
        case .apple: "Continuar com Apple"
        }
    }

    @ViewBuilder
    private var logo: some View {
        switch provider {
        case .google:
            Image(.googleLogo).resizable().scaledToFit()
        case .apple: Image(systemName: "apple.logo").resizable().scaledToFit()
        }
    }
}

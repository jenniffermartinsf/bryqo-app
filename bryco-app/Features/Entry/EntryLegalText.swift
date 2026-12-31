import SwiftUI

struct EntryLegalText: View {
    @ScaledMetric(relativeTo: .footnote) private var maxWidth = 260.0

    private static let text: AttributedString = {
        var text = AttributedString("Ao continuar, você concorda com a ")
        text += link("Privacidade", to: "https://bryqo.com.br/privacidade/")
        text += AttributedString(" e os ")
        text += link("Termos de Uso", to: "https://bryqo.com.br/termos/")
        text += AttributedString(".")
        return text
    }()

    private static func link(_ title: String, to address: String) -> AttributedString {
        var link = AttributedString(title)
        link.link = URL(string: address)
        link.underlineStyle = .single
        return link
    }

    var body: some View {
        Text(Self.text)
            .font(.system(.footnote, design: .rounded))
            .foregroundStyle(EntryPalette.textSecondary)
            .tint(EntryPalette.textSecondary)
            .multilineTextAlignment(.center)
            .frame(maxWidth: maxWidth)
            .fixedSize(horizontal: false, vertical: true)
    }
}

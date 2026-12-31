import BryqoDomain
import SwiftUI

/// The way into the workshop, in Aprender.
struct WorkshopRow: View {
    let workshop: Workshop

    static func progress(_ workshop: Workshop) -> String {
        let total = workshop.items.count
        return "\(workshop.solvedCount) de \(total) \(total == 1 ? "desafio resolvido" : "desafios resolvidos")"
    }

    var body: some View {
        NavigationLink(value: LearnRoute.workshop) {
            BryqoRow(
                title: "Oficina do Brix",
                detail: workshop.items.allSatisfy { $0.status == .locked }
                    ? "Desafios de código. O primeiro abre com as lições." : Self.progress(workshop)
            ) {
                Image(systemName: "hammer.fill")
                    .font(.title3)
                    .foregroundStyle(BryqoTheme.sun)
                    .accessibilityHidden(true)
            }
        }
        .buttonStyle(PressScaleButtonStyle())
    }
}

import SwiftUI

struct NotesView: View {
    let unit: UnitNotes

    var body: some View {
        ScrollView {
            LazyVStack(alignment: .leading, spacing: BryqoTheme.Spacing.xl) {
                BryqoScreenTitle(title: "Notas de \(unit.unitTitle)")
                ForEach(unit.notes) { note in
                    BryqoDivider()
                    VStack(alignment: .leading, spacing: BryqoTheme.Spacing.sm) {
                        Text(note.lessonTitle)
                            .font(.subheadline.weight(.semibold))
                            .foregroundStyle(BryqoTheme.river)
                        Text(note.title)
                            .font(.title3.bold())
                            .foregroundStyle(BryqoTheme.textPrimary)
                        Text(note.body)
                            .font(.body)
                            .foregroundStyle(BryqoTheme.textSecondary)
                    }
                    .accessibilityElement(children: .combine)
                }
            }
            .padding(.horizontal, BryqoTheme.Spacing.xl)
            .padding(.bottom, BryqoTheme.Spacing.xxl)
            .bryqoReadableWidth()
        }
        .background(BryqoTheme.background)
        .navigationBarTitleDisplayMode(.inline)
    }
}

#Preview {
    NotesView(unit: UnitNotes(id: "u", unitTitle: "Lógica de Programação", notes: [
        .init(id: "n", lessonTitle: "Instruções Precisas", title: "Precisão é tudo",
              body: "Programar é comunicar instruções sem ambiguidade. Toda ambiguidade vira bug."),
    ]))
}

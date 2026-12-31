import BryqoDomain
import SwiftUI

/// Every challenge, with what opens the ones still closed.
struct WorkshopView: View {
    let appState: BryqoAppState
    let cards: Namespace.ID

    @State private var level: ChallengeLevel?
    @State private var topic: ChallengeTopic?

    var body: some View {
        let workshop = appState.workshop
        let items = workshop.items.filter {
            (level == nil || $0.challenge.level == level) && (topic == nil || $0.challenge.topic == topic)
        }
        ScrollView {
            VStack(alignment: .leading, spacing: BryqoTheme.Spacing.xl) {
                VStack(alignment: .leading, spacing: BryqoTheme.Spacing.sm) {
                    BryqoScreenTitle(title: "Oficina do Brix")
                    Text("Monte o código com blocos, execute e veja se funciona.")
                        .font(.body)
                        .foregroundStyle(BryqoTheme.textSecondary)
                    if !workshop.items.isEmpty {
                        Text(WorkshopRow.progress(workshop))
                            .font(.subheadline.bold())
                            .foregroundStyle(BryqoTheme.sun)
                    }
                }
                filters(workshop.items.map(\.challenge))
                if items.isEmpty && !workshop.items.isEmpty {
                    Text("Nenhum desafio combina com esses filtros.")
                        .font(.body)
                        .foregroundStyle(BryqoTheme.textSecondary)
                }
                VStack(spacing: 0) {
                    ForEach(items) { item in
                        BryqoDivider()
                        if item.status == .locked {
                            ChallengeRow(item: item)
                        } else {
                            NavigationLink(value: LearnRoute.challenge(item.id)) { ChallengeRow(item: item) }
                                .buttonStyle(PressScaleButtonStyle())
                                .matchedTransitionSource(id: item.id, in: cards)
                        }
                    }
                }
            }
            .padding(.horizontal, BryqoTheme.Spacing.xl)
            .padding(.bottom, BryqoTheme.Spacing.xxl)
            .bryqoReadableWidth()
        }
        .background(BryqoTheme.background)
        .navigationBarTitleDisplayMode(.inline)
        .task { _ = await appState.content.challenges() }
    }

    /// Only what some challenge has.
    private func filters(_ challenges: [Challenge]) -> some View {
        BryqoAdaptiveStack(spacing: BryqoTheme.Spacing.sm) {
            FilterMenu(
                everything: "Todos os níveis", selection: $level,
                options: ChallengeLevel.allCases.filter { level in challenges.contains { $0.level == level } }, name: \.name
            )
            FilterMenu(
                everything: "Todos os assuntos", selection: $topic,
                options: ChallengeTopic.allCases.filter { topic in challenges.contains { $0.topic == topic } }, name: \.name
            )
        }
    }
}

private struct FilterMenu<Value: Hashable>: View {
    let everything: String
    @Binding var selection: Value?
    let options: [Value]
    let name: (Value) -> String

    var body: some View {
        Menu {
            Picker(everything, selection: $selection) {
                Text(everything).tag(Value?.none)
                ForEach(options, id: \.self) { Text(name($0)).tag(Value?.some($0)) }
            }
        } label: {
            HStack(spacing: 6) {
                Text(selection.map(name) ?? everything)
                Image(systemName: "chevron.down").font(.caption.bold())
            }
            .font(.subheadline.weight(.semibold))
            .foregroundStyle(selection == nil ? BryqoTheme.textPrimary : BryqoTheme.primary)
            .padding(.horizontal, 14)
            .padding(.vertical, BryqoTheme.Spacing.sm)
            .frame(minHeight: 44)
            .background(selection == nil ? BryqoTheme.option : BryqoTheme.optionSelected, in: .rect(cornerRadius: 22))
            .overlay { RoundedRectangle(cornerRadius: 22).strokeBorder(selection == nil ? BryqoTheme.optionBorder : BryqoTheme.primary) }
        }
    }
}

private struct ChallengeRow: View {
    let item: WorkshopItem

    var body: some View {
        BryqoRow(
            title: item.challenge.title, detail: detail,
            tint: item.status == .locked ? Color(hex: 0xB4BBB4) : BryqoTheme.textPrimary
        ) {
            Image(systemName: icon)
                .font(.title3)
                .foregroundStyle(tint)
                .accessibilityHidden(true)
        }
        .accessibilityElement(children: .combine)
        .accessibilityValue(item.status == .solved ? "Resolvido" : item.status == .locked ? "Bloqueado" : "")
    }

    private var detail: String {
        let kind = "\(item.challenge.level.name), \(item.challenge.topic.name)"
        if item.status == .locked {
            return "\(kind)\nAbre depois de: \(item.missingLessonTitles.joined(separator: ", "))"
        }
        return item.isResting ? "\(kind)\nVocê viu a solução hoje. Volta a valer XP amanhã." : kind
    }

    private var icon: String {
        switch item.status {
        case .locked: "lock.fill"
        case .open: "play.circle.fill"
        case .solved: "checkmark.circle.fill"
        }
    }

    private var tint: Color {
        switch item.status {
        case .locked: BryqoTheme.stone
        case .open: BryqoTheme.sun
        case .solved: BryqoTheme.success
        }
    }
}

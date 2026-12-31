import BryqoDomain
import SwiftData
import SwiftUI

/// What the learner carries: the state of the memory, the reviews ahead, the notes and the materials.
struct BackpackView: View {
    let appState: BryqoAppState
    @Bindable var router: AppRouter

    /// Every lesson in spaced repetition, soonest first.
    @Query(sort: \LessonReview.nextReviewAt) private var reviews: [LessonReview]
    @Namespace private var cards

    var body: some View {
        let schedule = ReviewSchedule.make(
            from: reviews.map(\.reviewState), lessonTitle: { appState.lesson(for: $0)?.title }, now: appState.now()
        )
        NavigationStack(path: $router.backpackPath) {
            ScrollView {
                VStack(alignment: .leading, spacing: BryqoTheme.Spacing.xl) {
                    BackpackHeader(dueCount: schedule.dueNow.count)
                    MemoryStatus(schedule: schedule) { router.backpackPath.append(.review) }
                    if !schedule.isEmpty {
                        BryqoDivider()
                        reviewList(schedule.dueNow + schedule.upcoming)
                    }
                    let notes = UnitNotes.list(
                        units: appState.content.units, completed: appState.progress.completedLessonIds
                    )
                    if !notes.isEmpty {
                        VStack(spacing: 0) {
                            ForEach(notes) { unit in
                                BryqoDivider()
                                NavigationLink(value: LearnRoute.notes(unit)) { NotesRow(unit: unit) }
                                    .buttonStyle(PressScaleButtonStyle())
                            }
                        }
                    }
                    if !appState.progress.earnedMaterials.isEmpty {
                        VStack(spacing: 0) {
                            BryqoDivider()
                            materials
                        }
                    }
                }
                .padding(BryqoTheme.Spacing.xl)
                .bryqoReadableWidth()
            }
            .background(BryqoTheme.background)
            .toolbarVisibility(.hidden, for: .navigationBar)
            .learnRouteDestinations(appState: appState, router: router, cards: cards)
        }
    }

    private func reviewList(_ items: [ReviewScheduleItem]) -> some View {
        VStack(alignment: .leading, spacing: BryqoTheme.Spacing.xs) {
            BryqoAdaptiveStack(verticalAlignment: .firstTextBaseline) {
                BryqoSectionTitle(title: "Próximas revisões")
                Text(items.count == 1 ? "1 agendada" : "\(items.count) agendadas")
                    .font(.footnote.monospaced())
                    .foregroundStyle(BryqoTheme.textSecondary)
                    .fixedSize()
            }
            ForEach(items, id: \.lessonId) { item in
                if item != items.first { BryqoDivider() }
                if let lesson = appState.lesson(for: item.lessonId) {
                    NavigationLink(value: LearnRoute.reviewLesson(lesson)) { ReviewRow(item: item) }
                        .buttonStyle(PressScaleButtonStyle())
                        .accessibilityHint("Revisar")
                }
            }
        }
    }

    private var materials: some View {
        let names = appState.progress.earnedMaterials
        return BryqoRow(
            title: "Materiais", detail: names.formatted(.list(type: .and).locale(Locale(identifier: "pt_BR")))
        ) {
            Text(names.count, format: .number)
                .font(.title2.bold().monospacedDigit())
                .foregroundStyle(BryqoTheme.sun)
        }
        .accessibilityElement(children: .combine)
    }
}

private struct BackpackHeader: View {
    let dueCount: Int

    var body: some View {
        BryqoAdaptiveStack {
            BryqoScreenTitle(title: "Mochila")
                .frame(maxWidth: .infinity, alignment: .leading)
            Label(
                dueCount == 0 ? "Em dia" : dueCount == 1 ? "1 pendente" : "\(dueCount) pendentes",
                systemImage: dueCount == 0 ? "checkmark.seal.fill" : "arrow.triangle.2.circlepath"
            )
            .font(.subheadline.bold())
            .foregroundStyle(dueCount == 0 ? BryqoTheme.success : BryqoTheme.sun)
            .fixedSize()
        }
    }
}

/// Reviews waiting, everything up to date, or a backpack still empty.
private struct MemoryStatus: View {
    let schedule: ReviewSchedule
    let onReview: () -> Void

    private var dueCount: Int { schedule.dueNow.count }

    var body: some View {
        VStack(alignment: .leading, spacing: BryqoTheme.Spacing.lg) {
            BryqoAdaptiveStack(spacing: BryqoTheme.Spacing.lg) {
                BrixAvatar(mood: dueCount > 0 ? .thinking : schedule.isEmpty ? .neutral : .happy, size: 84)
                VStack(alignment: .leading, spacing: BryqoTheme.Spacing.xs) {
                    Text(title)
                        .font(.title2.bold())
                        .foregroundStyle(BryqoTheme.textPrimary)
                    Text(message)
                        .font(.subheadline)
                        .foregroundStyle(BryqoTheme.textSecondary)
                }
                .fixedSize(horizontal: false, vertical: true)
                .accessibilityElement(children: .combine)
            }
            if dueCount > 0 {
                BryqoPrimaryButton(title: "Revisar agora", action: onReview)
            }
        }
    }

    private var title: String {
        if dueCount > 0 { return dueCount == 1 ? "1 revisão para hoje" : "\(dueCount) revisões para hoje" }
        return schedule.isEmpty ? "Mochila vazia, por enquanto" : "Memória fortalecida"
    }

    private var message: String {
        if dueCount > 0 { return "Revisar agora fixa o conteúdo antes que ele comece a sumir." }
        guard let next = schedule.upcoming.first else {
            return "Cada lição concluída entra aqui com uma revisão agendada e um resumo para consultar offline."
        }
        return "Nenhuma revisão pendente agora. O próximo retorno é \(next.when.lowercased())."
    }
}

private struct ReviewRow: View {
    let item: ReviewScheduleItem

    var body: some View {
        HStack(spacing: BryqoTheme.Spacing.md) {
            Circle()
                .fill(item.isDue ? BryqoTheme.sun : BryqoTheme.river)
                .frame(width: 9, height: 9)
            BryqoRow(title: item.title, detail: item.detail) {
                Text(verbatim: "\(item.strength)%")
                    .font(.title2.bold().monospacedDigit())
                    .foregroundStyle(BryqoTheme.success)
            }
        }
        .accessibilityElement(children: .ignore)
        .accessibilityLabel("\(item.title), revisão: \(item.detail), memória em \(item.strength) por cento")
    }
}

private struct NotesRow: View {
    let unit: UnitNotes

    var body: some View {
        HStack(spacing: BryqoTheme.Spacing.md) {
            Image(systemName: "book.fill")
                .font(.title3)
                .foregroundStyle(BryqoTheme.sun)
                .accessibilityHidden(true)
            BryqoRow(title: "Notas de \(unit.unitTitle)", detail: unit.countText) {
                Image(systemName: "chevron.right")
                    .font(.subheadline.weight(.semibold))
                    .foregroundStyle(BryqoTheme.textSecondary)
                    .accessibilityHidden(true)
            }
        }
    }
}

#Preview {
    let appState = BryqoAppState(inMemory: true)
    BackpackView(appState: appState, router: AppRouter())
        .modelContainer(appState.modelContainer)
}

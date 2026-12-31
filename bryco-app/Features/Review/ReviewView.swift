import BryqoDomain
import SwiftData
import SwiftUI

/// What to review now and when everything else comes back.
struct ReviewView: View {
    let appState: BryqoAppState
    let onReview: (Lesson) -> Void

    @Query(sort: \LessonReview.nextReviewAt) private var reviews: [LessonReview]

    var body: some View {
        let agenda = ReviewAgenda(
            reviews: reviews.map(\.reviewState), units: appState.content.units,
            lessonsWithQuestions: Set(appState.content.loadedQuestions.map(\.lessonId)), now: appState.now()
        )
        ScrollView {
            VStack(alignment: .leading, spacing: BryqoTheme.Spacing.xxl) {
                BryqoScreenTitle(title: "Revisões")
                ReviewSummaryView(summary: agenda.summary, onReview: onReview)
                ForEach(ReviewAgenda.Section.allCases, id: \.self) { section in
                    let items = agenda.items.filter { $0.section == section }
                    if !items.isEmpty { list(section, items) }
                }
            }
            .padding(.horizontal, BryqoTheme.Spacing.xl)
            .padding(.bottom, BryqoTheme.Spacing.xxl)
            .bryqoReadableWidth()
        }
        .background(BryqoTheme.background)
        .navigationBarTitleDisplayMode(.inline)
        .toolbar {
            ToolbarItem(placement: .topBarTrailing) {
                NavigationLink(value: LearnRoute.reviewSchedule) {
                    Label("Agenda de revisões", systemImage: "calendar")
                }
            }
        }
        .task { _ = await appState.content.questions() }
    }

    private func list(_ section: ReviewAgenda.Section, _ items: [ReviewAgenda.Item]) -> some View {
        VStack(alignment: .leading, spacing: BryqoTheme.Spacing.xs) {
            BryqoSectionTitle(title: section.title)
            ForEach(items) { item in
                if item != items.first { BryqoDivider() }
                NavigationLink(value: LearnRoute.reviewLesson(item.lesson)) {
                    BryqoRow(title: item.lesson.title, detail: "\(item.unitTitle), \(item.when)") {
                        Text(verbatim: "\(item.strength)%")
                            .font(.title2.bold().monospacedDigit())
                            .foregroundStyle(section == .now ? BryqoTheme.sun : BryqoTheme.success)
                    }
                }
                .buttonStyle(PressScaleButtonStyle())
                .accessibilityLabel(
                    "\(item.lesson.title). \(item.unitTitle), \(item.when). Memória em \(item.strength) por cento."
                )
                .accessibilityHint("Revisar")
            }
        }
    }
}

private struct ReviewSummaryView: View {
    let summary: ReviewAgenda.Summary
    let onReview: (Lesson) -> Void

    var body: some View {
        VStack(alignment: .leading, spacing: BryqoTheme.Spacing.lg) {
            BryqoAdaptiveStack(spacing: BryqoTheme.Spacing.lg) {
                BrixAvatar(mood: mood, size: 84)
                VStack(alignment: .leading, spacing: BryqoTheme.Spacing.xs) {
                    Text(title)
                        .font(.title2.bold())
                        .foregroundStyle(BryqoTheme.textPrimary)
                    Text(detail)
                        .font(.subheadline)
                        .foregroundStyle(BryqoTheme.textSecondary)
                }
                .fixedSize(horizontal: false, vertical: true)
                .accessibilityElement(children: .combine)
            }
            if case .due(_, _, _, let first) = summary {
                BryqoPrimaryButton(title: "Revisar agora") { onReview(first) }
            }
        }
    }

    private var mood: BrixMood {
        switch summary {
        case .due: .thinking
        case .upToDate: .happy
        case .empty: .neutral
        }
    }

    private var title: String {
        switch summary {
        case .due(let count, _, _, _): count == 1 ? "1 revisão para agora" : "\(count) revisões para agora"
        case .upToDate: "Tudo em dia"
        case .empty: "Nada para revisar ainda"
        }
    }

    private var detail: String {
        switch summary {
        case .due(_, let minutes, let maxXp, _): "Cerca de \(minutes) min, até \(maxXp) XP"
        case .upToDate(let next): "A próxima é \(next.lesson.title), \(next.when)."
        case .empty: "Conclua uma lição na trilha e ela volta aqui no dia certo, antes de você esquecer."
        }
    }
}

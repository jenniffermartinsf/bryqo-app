import BryqoDomain
import SwiftUI

struct AchievementsView: View {
    let appState: BryqoAppState

    private var progress: UserProgress { appState.progress }

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: BryqoTheme.Spacing.xl) {
                BryqoScreenTitle(title: "Conquistas")
                LevelHeader(level: appState.level, xp: progress.xp)
                BryqoDivider()
                BryqoMetricStrip(metrics: [
                    BryqoMetric(
                        value: progress.streakDays, label: progress.streakDays == 1 ? "dia seguido" : "dias seguidos",
                        tint: BryqoTheme.coral
                    ),
                    BryqoMetric(value: progress.xp, label: "XP total", tint: BryqoTheme.sun),
                    BryqoMetric(
                        value: appState.completedLessonCount, label: appState.completedLessonCount == 1 ? "lição" : "lições",
                        tint: BryqoTheme.success
                    ),
                ])
                BryqoDivider()
                StudyDays(today: appState.today, activeDays: progress.activityDates)
                BryqoDivider()
                milestones
            }
            .padding(BryqoTheme.Spacing.xl)
            .bryqoReadableWidth()
        }
        .background(BryqoTheme.background)
    }

    private var milestones: some View {
        VStack(alignment: .leading, spacing: BryqoTheme.Spacing.xs) {
            BryqoSectionTitle(title: "Marcos")
            ForEach(Array(Milestone.list(progress: progress).enumerated()), id: \.element.id) { index, milestone in
                if index > 0 { BryqoDivider() }
                MilestoneRow(milestone: milestone)
            }
        }
    }
}

private struct LevelHeader: View {
    let level: Level
    let xp: Int

    private var isLast: Bool { level.number == Level.thresholds.count }

    var body: some View {
        VStack(alignment: .leading, spacing: BryqoTheme.Spacing.md) {
            BryqoAdaptiveStack(spacing: BryqoTheme.Spacing.md, stacksFrom: .xxxLarge) {
                VStack(alignment: .leading, spacing: 2) {
                    Text("Nível \(level.number), \(level.name)")
                        .font(.title2.bold())
                        .foregroundStyle(BryqoTheme.textPrimary)
                    Text(caption)
                        .font(.subheadline)
                        .foregroundStyle(BryqoTheme.textSecondary)
                }
                .frame(maxWidth: .infinity, alignment: .leading)
                Text(isLast ? "\(xp) XP" : "\(xp) / \(level.xpForNextLevel) XP")
                    .font(.footnote.monospaced().bold())
                    .foregroundStyle(BryqoTheme.success)
                    .statusLabelSize()
            }
            BryqoProgressBar(progress: level.progress, tint: BryqoTheme.success, height: 6)
                .accessibilityHidden(true)
        }
        .accessibilityElement(children: .combine)
    }

    private var caption: String {
        switch level.number {
        case 1: "Você está construindo sua base."
        case 2: "Os fundamentos já estão de pé."
        case 3: "Você já pensa como quem programa."
        case 4: "Você enxerga o sistema inteiro."
        default: "Base sólida para qualquer desafio."
        }
    }
}

/// The last five weeks, from the oldest day to today, which has an outline.
private struct StudyDays: View {
    let today: CalendarDay
    let activeDays: Set<CalendarDay>

    private static let count = 35

    var body: some View {
        let days = (0..<Self.count).map { today.adding(days: $0 - Self.count + 1) }
        let active = days.count(where: activeDays.contains)
        VStack(alignment: .leading, spacing: BryqoTheme.Spacing.md) {
            BryqoAdaptiveStack(verticalAlignment: .firstTextBaseline) {
                BryqoSectionTitle(title: "Últimos \(Self.count) dias")
                Text(active == 1 ? "1 dia ativo" : "\(active) dias ativos")
                    .font(.footnote.monospaced().bold())
                    .foregroundStyle(BryqoTheme.success)
                    .statusLabelSize()
            }
            LazyVGrid(columns: Array(repeating: GridItem(.flexible(), spacing: 7), count: 7), spacing: 7) {
                ForEach(days, id: \.self) { day in
                    Capsule()
                        .fill(activeDays.contains(day) ? BryqoTheme.primary : BryqoTheme.surface)
                        .frame(height: 26)
                        .overlay {
                            if day == today { Capsule().strokeBorder(BryqoTheme.primary.opacity(0.7), lineWidth: 1.5) }
                        }
                }
            }
            .accessibilityHidden(true)
        }
        .accessibilityElement(children: .combine)
    }
}

private struct MilestoneRow: View {
    let milestone: Milestone

    var body: some View {
        HStack(spacing: BryqoTheme.Spacing.md) {
            Image(systemName: milestone.isEarned ? milestone.achievement.icon : "lock.fill")
                .font(.headline)
                .foregroundStyle(milestone.isEarned ? BryqoTheme.success : BryqoTheme.stone)
                .frame(width: 26)
                .accessibilityHidden(true)
            BryqoRow(
                title: milestone.achievement.title, detail: milestone.achievement.description,
                tint: milestone.isEarned ? BryqoTheme.textPrimary : Color(hex: 0xB4BBB4)
            ) {
                Text(milestone.isEarned ? "Desbloqueado" : "\(milestone.current) / \(milestone.target)")
                    .font(.footnote.monospaced().weight(.semibold))
                    .foregroundStyle(milestone.isEarned ? BryqoTheme.success : BryqoTheme.textSecondary)
                    .statusLabelSize()
                    .accessibilityLabel(
                        milestone.isEarned ? "Desbloqueado" : "\(milestone.current) de \(milestone.target)"
                    )
            }
        }
        .accessibilityElement(children: .combine)
    }
}

#Preview {
    AchievementsView(appState: BryqoAppState(inMemory: true))
}

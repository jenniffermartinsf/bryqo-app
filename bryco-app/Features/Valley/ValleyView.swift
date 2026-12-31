import BryqoDomain
import SwiftUI

struct ValleyView: View {
    let appState: BryqoAppState
    @Bindable var router: AppRouter

    @Namespace private var cards
    @State private var showsNoHearts = false
    @State private var lessonsWithQuestions: Set<String> = []

    private var project: ValleyProject? { appState.valleyProject }

    var body: some View {
        NavigationStack(path: $router.valleyPath) {
            ScrollView {
                VStack(spacing: BryqoTheme.Spacing.lg) {
                    ValleyHeader(
                        name: appState.profile?.displayName ?? "construtor",
                        streakDays: appState.progress.streakDays,
                        xp: appState.progress.xp
                    )
                    if let project {
                        ValleyScene(project: project)
                        ProjectCard(project: project, cards: cards, onContinue: open)
                    }
                    DailyGoalCard(earnedXp: appState.progress.dailyXpEarned, goalXp: appState.dailyGoal.xp)
                    let firmness = appState.unitFirmness(lessonsWithQuestions: lessonsWithQuestions)
                    if !firmness.isEmpty {
                        FirmnessCard(units: firmness)
                    }
                }
                .padding(.horizontal, BryqoTheme.Spacing.xl)
                .padding(.vertical, BryqoTheme.Spacing.lg)
                .bryqoReadableWidth()
            }
            .background(BryqoTheme.background)
            .learnRouteDestinations(appState: appState, cards: cards)
            .sheet(isPresented: $showsNoHearts) { NoHeartsSheet(appState: appState) }
            .task {
                lessonsWithQuestions = Set(await appState.content.questions().map(\.lessonId))
            }
        }
    }

    private func open(_ lesson: Lesson) {
        if appState.progress.hearts == 0 {
            showsNoHearts = true
        } else {
            router.valleyPath.append(.lesson(lesson))
        }
    }
}

// MARK: - Header

private struct ValleyHeader: View {
    let name: String
    let streakDays: Int
    let xp: Int

    var body: some View {
        BryqoAdaptiveStack(spacing: BryqoTheme.Spacing.lg, stacksFrom: .xxxLarge) {
            HStack(spacing: BryqoTheme.Spacing.md) {
                Image(decorative: "BryqoIcon")
                    .resizable()
                    .scaledToFill()
                    .frame(width: 42, height: 42)
                    .clipShape(.circle)
                    .overlay { Circle().strokeBorder(Color(hex: 0x618E6C), lineWidth: 1.5) }
                Text(name)
                    .font(.title3.bold())
                    .foregroundStyle(BryqoTheme.textPrimary)
                    .accessibilityAddTraits(.isHeader)
            }
            .frame(maxWidth: .infinity, alignment: .leading)

            HStack(alignment: .top, spacing: BryqoTheme.Spacing.lg) {
                HeaderStat(value: streakDays, unit: streakDays == 1 ? "dia" : "dias", icon: "flame.fill", tint: BryqoTheme.coral)
                    .accessibilityLabel("Sequência de \(streakDays) \(streakDays == 1 ? "dia" : "dias")")
                HeaderStat(value: xp, unit: "XP", icon: "star.fill", tint: BryqoTheme.sun)
                    .accessibilityLabel("\(xp) pontos de experiência")
            }
            // The name wraps before a number does.
            .layoutPriority(1)
        }
    }
}

/// The number first, with its name small below.
private struct HeaderStat: View {
    let value: Int
    let unit: String
    let icon: String
    let tint: Color

    var body: some View {
        VStack(spacing: 0) {
            HStack(spacing: BryqoTheme.Spacing.xs) {
                Image(systemName: icon)
                    .font(.subheadline)
                    .foregroundStyle(tint)
                Text(value, format: .number)
                    .font(.title2.bold().monospacedDigit())
                    .foregroundStyle(BryqoTheme.textPrimary)
                    .contentTransition(.numericText())
            }
            Text(unit)
                .font(.footnote)
                .foregroundStyle(BryqoTheme.textSecondary)
        }
        .fixedSize()
        .accessibilityElement(children: .ignore)
    }
}

// MARK: - Work in progress

private struct ProjectCard: View {
    let project: ValleyProject
    let cards: Namespace.ID
    let onContinue: (Lesson) -> Void

    var body: some View {
        VStack(alignment: .leading, spacing: BryqoTheme.Spacing.lg) {
            VStack(alignment: .leading, spacing: BryqoTheme.Spacing.xs) {
                Text(project.nextLesson?.title ?? "Vale completo!")
                    .font(.title2.bold())
                    .foregroundStyle(BryqoTheme.textPrimary)
                    .accessibilityAddTraits(.isHeader)
                Text(project.nextLesson == nil ? Self.doneDescription : project.unitTitle)
                    .font(.subheadline)
                    .foregroundStyle(BryqoTheme.textSecondary)
            }

            VStack(alignment: .leading, spacing: BryqoTheme.Spacing.sm) {
                LessonSegments(
                    done: project.completedLessons,
                    total: project.totalLessons,
                    current: project.nextLesson == nil ? nil : project.completedLessons
                )
                Text("\(project.completedLessons) de \(project.totalLessons) lições")
                    .font(.footnote.weight(.semibold))
                    .foregroundStyle(BryqoTheme.textSecondary)
            }

            if let lesson = project.nextLesson {
                BryqoPrimaryButton(title: "Continuar construindo") { onContinue(lesson) }
            }
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .bryqoCard(padding: BryqoTheme.Spacing.xl)
        .matchedTransitionSource(id: project.nextLesson?.id ?? "", in: cards) {
            $0.clipShape(.rect(cornerRadius: BryqoTheme.Radius.card))
        }
    }

    private static let doneDescription =
        "Você concluiu todas as lições. O treino do dia e as revisões mantêm a base firme."
}

/// One segment per lesson: the ones done are water, the current one is amber.
private struct LessonSegments: View {
    let done: Int
    let total: Int
    let current: Int?

    var body: some View {
        HStack(spacing: BryqoTheme.Spacing.xs) {
            ForEach(0..<total, id: \.self) { index in
                Capsule()
                    .fill(index < done ? BryqoTheme.river : index == current ? BryqoTheme.sun : BryqoTheme.track)
                    .frame(height: 6)
            }
        }
        .accessibilityHidden(true)
    }
}

// MARK: - Daily goal

private struct DailyGoalCard: View {
    let earnedXp: Int
    let goalXp: Int

    @ScaledMetric(relativeTo: .title2) private var ringSize: CGFloat = 46

    private var isReached: Bool { earnedXp >= goalXp }

    var body: some View {
        BryqoAdaptiveStack(spacing: BryqoTheme.Spacing.lg) {
            ring
            VStack(alignment: .leading, spacing: 2) {
                Text("\(earnedXp) / \(goalXp) XP")
                    .font(.title2.bold().monospacedDigit())
                    .foregroundStyle(BryqoTheme.textPrimary)
                    .contentTransition(.numericText())
                Text(isReached ? "Meta atingida hoje!" : "Faltam \(goalXp - earnedXp) XP para a meta de hoje")
                    .font(.subheadline)
                    .foregroundStyle(isReached ? BryqoTheme.success : BryqoTheme.textSecondary)
            }
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .bryqoCard(padding: BryqoTheme.Spacing.xl)
        .accessibilityElement(children: .combine)
    }

    private var ring: some View {
        ZStack {
            Circle().stroke(BryqoTheme.elevatedSurface, lineWidth: 4)
            Circle()
                .trim(from: 0, to: min(1, Double(earnedXp) / Double(goalXp)))
                .stroke(isReached ? BryqoTheme.success : BryqoTheme.sun, style: StrokeStyle(lineWidth: 4, lineCap: .round))
                .rotationEffect(.degrees(-90))
            if isReached {
                Image(systemName: "checkmark")
                    .font(.headline.bold())
                    .foregroundStyle(BryqoTheme.success)
            }
        }
        .padding(2)
        .frame(width: ringSize, height: ringSize)
        .accessibilityHidden(true)
    }
}

// MARK: - Firmness

/// Each work already started, with how much of it trainings and reviews have made firm.
private struct FirmnessCard: View {
    let units: [UnitFirmness]

    var body: some View {
        VStack(alignment: .leading, spacing: BryqoTheme.Spacing.xl) {
            VStack(alignment: .leading, spacing: BryqoTheme.Spacing.xs) {
                Text("Firmeza da base")
                    .font(.title3.weight(.semibold))
                    .foregroundStyle(BryqoTheme.textPrimary)
                    .accessibilityAddTraits(.isHeader)
                Text("Acertar em dias diferentes firma cada conceito.")
                    .font(.subheadline)
                    .foregroundStyle(BryqoTheme.textSecondary)
            }
            ForEach(units) { unit in
                row(unit)
            }
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .bryqoCard(padding: BryqoTheme.Spacing.xl)
    }

    private func row(_ unit: UnitFirmness) -> some View {
        VStack(alignment: .leading, spacing: BryqoTheme.Spacing.sm) {
            HStack(alignment: .firstTextBaseline) {
                Text(unit.name)
                    .font(.headline)
                    .foregroundStyle(BryqoTheme.textPrimary)
                    .frame(maxWidth: .infinity, alignment: .leading)
                Text("\(unit.percent)%")
                    .font(.headline.monospacedDigit())
                    .foregroundStyle(BryqoTheme.textPrimary)
            }
            BryqoProgressBar(progress: unit.progress, accessibilityLabel: "Firmeza")
                .accessibilityHidden(true)
            if unit.needsReinforcement {
                Text("Precisa de reforço: há revisão esperando")
                    .font(.footnote)
                    .foregroundStyle(BryqoTheme.coral)
            }
        }
        .accessibilityElement(children: .combine)
    }
}

#Preview {
    ValleyView(appState: BryqoAppState(inMemory: true), router: AppRouter())
}

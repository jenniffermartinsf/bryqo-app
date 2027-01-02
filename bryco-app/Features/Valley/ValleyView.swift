import BryqoDomain
import SwiftUI

struct ValleyView: View {
    let appState: BryqoAppState
    @Bindable var router: AppRouter

    @Namespace private var cards
    @State private var showsNoHearts = false

    private var project: ValleyProject? { appState.valleyProject }

    var body: some View {
        NavigationStack(path: $router.valleyPath) {
            SceneBeside(isActive: project != nil) {
                if let project { ValleyPanorama(project: project).accessibilityHidden(true) }
            } page: { isBeside in
                page(isBeside: isBeside)
            }
            .background(BryqoTheme.background)
            .toolbarVisibility(.hidden, for: .navigationBar)
            .learnRouteDestinations(appState: appState, router: router, cards: cards)
            .sheet(isPresented: $showsNoHearts) { NoHeartsSheet(appState: appState) }
            .task { _ = await appState.content.questions() }
            .task { await appState.loadAvatar() }
        }
    }

    private func page(isBeside: Bool) -> some View {
        GeometryReader { proxy in
            let topInset = proxy.safeAreaInsets.top
            let sceneHeight = isBeside ? 0 : ValleyPanorama.height(in: proxy.size, perWidth: 0.9)
            ScrollView {
                VStack(spacing: BryqoTheme.Spacing.xxl) {
                    if let project {
                        ValleyScene(
                            project: project, height: sceneHeight, isBeside: isBeside, topInset: topInset
                        ) { header }
                    } else {
                        header
                            .padding(.horizontal, BryqoTheme.Spacing.xl)
                            .padding(.top, topInset)
                            .bryqoReadableWidth()
                    }
                    VStack(spacing: BryqoTheme.Spacing.xxl) {
                        if let project {
                            CurrentLesson(project: project, cards: cards, onContinue: open)
                        }
                        BryqoDivider()
                        DailyGoalRow(earnedXp: appState.progress.dailyXpEarned, goal: appState.dailyGoal)
                        let training = appState.trainingStatus
                        if training != .unavailable {
                            BryqoDivider()
                            TrainingRow(status: training)
                                // The row has its own margins, for lists without gaps.
                                .padding(.vertical, -BryqoTheme.Spacing.md)
                        }
                        let firmness = appState.unitFirmness(
                            lessonsWithQuestions: Set(appState.content.loadedQuestions.map(\.lessonId))
                        )
                        if !firmness.isEmpty {
                            BryqoDivider()
                            FirmnessSection(units: firmness)
                        }
                    }
                    .padding(.horizontal, BryqoTheme.Spacing.xl)
                    .bryqoReadableWidth()
                }
                .padding(.bottom, BryqoTheme.Spacing.xxl)
            }
            .ignoresSafeArea(edges: .top)
            .modifier(StatusBarCover(height: topInset, sceneHeight: sceneHeight))
        }
    }

    private var header: some View {
        ValleyHeader(
            photo: appState.avatarImage,
            name: appState.profile?.displayName ?? DisplayName.fallback,
            streakDays: appState.progress.streakDays,
            xp: appState.progress.xp
        )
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
    /// The Brix takes its place while there is none.
    let photo: UIImage?
    let name: String
    let streakDays: Int
    let xp: Int

    var body: some View {
        BryqoAdaptiveStack(spacing: BryqoTheme.Spacing.lg, stacksFrom: .xxxLarge) {
            HStack(spacing: BryqoTheme.Spacing.md) {
                (photo.map(Image.init(uiImage:)) ?? Image("BryqoIcon"))
                    .resizable()
                    .scaledToFill()
                    .frame(width: 42, height: 42)
                    .clipShape(.circle)
                    .overlay { Circle().strokeBorder(Color(hex: 0x618E6C), lineWidth: 1.5) }
                    .accessibilityHidden(true)
                Text(name)
                    .font(.title3.bold())
                    .foregroundStyle(BryqoTheme.textPrimary)
                    .accessibilityAddTraits(.isHeader)
            }
            .frame(maxWidth: .infinity, alignment: .leading)

            // Large numbers at a large text size go one under the other.
            ViewThatFits(in: .horizontal) {
                HStack(spacing: BryqoTheme.Spacing.sm) { stats }
                VStack(alignment: .leading, spacing: BryqoTheme.Spacing.sm) { stats }
            }
            // The name wraps before a number does.
            .layoutPriority(1)
        }
    }

    @ViewBuilder
    private var stats: some View {
        HeaderStat(text: streakDays.formatted(), icon: "flame.fill", tint: BryqoTheme.coral)
            .accessibilityLabel("Sequência de \(streakDays) \(streakDays == 1 ? "dia" : "dias")")
        HeaderStat(text: "\(xp.formatted()) XP", icon: "star.fill", tint: BryqoTheme.sun)
            .accessibilityLabel("\(xp) pontos de experiência")
    }
}

/// The icon and the number inside a tag, as on Android.
private struct HeaderStat: View {
    let text: String
    let icon: String
    let tint: Color

    var body: some View {
        HStack(spacing: BryqoTheme.Spacing.xs) {
            Image(systemName: icon)
                .foregroundStyle(tint)
            Text(text)
                .bold()
                .monospacedDigit()
                .foregroundStyle(Color(hex: 0xD5D9D2))
                .contentTransition(.numericText())
        }
        .font(.subheadline)
        .padding(.horizontal, 10)
        .padding(.vertical, 6)
        .background(BryqoTheme.elevatedSurface, in: .capsule)
        .overlay { Capsule().strokeBorder(BryqoTheme.border) }
        .fixedSize()
        .accessibilityElement(children: .ignore)
    }
}

// MARK: - Current lesson

private struct CurrentLesson: View {
    let project: ValleyProject
    let cards: Namespace.ID
    let onContinue: (Lesson) -> Void

    var body: some View {
        VStack(alignment: .leading, spacing: BryqoTheme.Spacing.lg) {
            VStack(alignment: .leading, spacing: BryqoTheme.Spacing.sm) {
                HStack(alignment: .firstTextBaseline) {
                    Text(project.unitTitle)
                        .font(.subheadline.weight(.semibold))
                        .foregroundStyle(BryqoTheme.river)
                        .frame(maxWidth: .infinity, alignment: .leading)
                    Text(verbatim: "\(project.completedLessons) / \(project.totalLessons)")
                        .font(.footnote.monospaced().bold())
                        .foregroundStyle(BryqoTheme.sun)
                        .fixedSize()
                        .accessibilityLabel("\(project.completedLessons) de \(project.totalLessons) lições")
                }
                BryqoTopicTitle(title: project.nextLesson?.title ?? "Vale completo!")
            }

            LessonSegments(done: project.completedLessons, total: project.totalLessons)

            if let lesson = project.nextLesson {
                BryqoPrimaryButton(title: "Continuar construindo") { onContinue(lesson) }
            } else {
                Text("Você concluiu todas as lições. O treino do dia e as revisões mantêm a base firme.")
                    .font(.subheadline)
                    .foregroundStyle(BryqoTheme.textSecondary)
            }
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .matchedTransitionSource(id: project.nextLesson?.id ?? "", in: cards)
    }
}

/// One segment per lesson: green for the ones done, amber for the current one.
private struct LessonSegments: View {
    let done: Int
    let total: Int

    var body: some View {
        HStack(spacing: BryqoTheme.Spacing.xs) {
            ForEach(0..<total, id: \.self) { index in
                Capsule()
                    .fill(index < done ? BryqoTheme.primary : index == done ? BryqoTheme.sun : BryqoTheme.track)
                    .frame(height: 6)
            }
        }
        .accessibilityHidden(true)
    }
}

// MARK: - Daily goal

private struct DailyGoalRow: View {
    let earnedXp: Int
    let goal: DailyGoal

    @ScaledMetric(relativeTo: .title2) private var ringSize: CGFloat = 46

    private var isReached: Bool { earnedXp >= goal.xp }

    var body: some View {
        BryqoAdaptiveStack(spacing: BryqoTheme.Spacing.lg) {
            ring
            VStack(alignment: .leading, spacing: 2) {
                Text(isReached ? "Meta diária atingida" : "Meta diária")
                    .font(.headline)
                    .foregroundStyle(BryqoTheme.textPrimary)
                Text("Ritmo \(goal.title)")
                    .font(.subheadline)
                    .foregroundStyle(BryqoTheme.textSecondary)
            }
            .frame(maxWidth: .infinity, alignment: .leading)
            VStack(alignment: .trailing, spacing: 0) {
                Text(earnedXp, format: .number)
                    .font(.title2.bold().monospacedDigit())
                    .foregroundStyle(BryqoTheme.textPrimary)
                    .contentTransition(.numericText())
                Text("de \(goal.xp) XP")
                    .font(.footnote.weight(.semibold))
                    .foregroundStyle(BryqoTheme.textSecondary)
            }
        }
        .accessibilityElement(children: .combine)
    }

    private var ring: some View {
        ZStack {
            Circle().stroke(BryqoTheme.track, lineWidth: 2.5)
            Circle()
                .trim(from: 0, to: min(1, Double(earnedXp) / Double(goal.xp)))
                .stroke(isReached ? BryqoTheme.success : BryqoTheme.sun, style: StrokeStyle(lineWidth: 2.5, lineCap: .round))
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
private struct FirmnessSection: View {
    let units: [UnitFirmness]

    var body: some View {
        VStack(alignment: .leading, spacing: BryqoTheme.Spacing.xl) {
            VStack(alignment: .leading, spacing: BryqoTheme.Spacing.xs) {
                BryqoSectionTitle(title: "Firmeza da base")
                Text("Acertar em dias diferentes firma cada conceito.")
                    .font(.subheadline)
                    .foregroundStyle(BryqoTheme.textSecondary)
            }
            ForEach(units) { unit in
                row(unit)
            }
        }
    }

    private func row(_ unit: UnitFirmness) -> some View {
        VStack(alignment: .leading, spacing: BryqoTheme.Spacing.sm) {
            HStack(alignment: .firstTextBaseline) {
                Text(unit.name)
                    .font(.headline)
                    .foregroundStyle(BryqoTheme.textPrimary)
                    .frame(maxWidth: .infinity, alignment: .leading)
                Text(verbatim: "\(unit.percent)%")
                    .font(.title2.bold().monospacedDigit())
                    .foregroundStyle(BryqoTheme.textPrimary)
            }
            BryqoProgressBar(progress: unit.progress, height: 6, accessibilityLabel: "Firmeza")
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

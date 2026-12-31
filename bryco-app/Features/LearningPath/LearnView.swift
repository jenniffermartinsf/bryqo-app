import BryqoDomain
import SwiftUI

/// The unit's lessons on the river and, below, the chosen one with its button.
struct LearnView: View {
    let appState: BryqoAppState
    @Bindable var router: AppRouter

    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @Environment(\.dynamicTypeSize) private var dynamicTypeSize
    @Namespace private var cards
    @State private var showsTrackMap = false
    @State private var showsNoHearts = false
    /// The lesson the learner tapped; `nil` follows their progress.
    @State private var chosen: TrailStop?

    private static let topId = "top"

    var body: some View {
        let trail = appState.learnTrail
        NavigationStack(path: $router.learnPath) {
            ScrollViewReader { proxy in
                ScrollView {
                    VStack(spacing: 0) {
                        // At the accessibility sizes a fixed header would take half the screen.
                        if dynamicTypeSize.isAccessibilitySize { header(trail) }
                        if let stop = stop(in: trail), let unit = trail.units.first(where: { $0.id == stop.unitId }) {
                            river(unit, stop).id(Self.topId)
                            VStack(alignment: .leading, spacing: BryqoTheme.Spacing.xl) {
                                lesson(unit, stop)
                                BryqoDivider()
                                VStack(spacing: 0) {
                                    today
                                    otherUnits(trail, shown: unit.id) { id in
                                        show(id, in: trail)
                                        withAnimation(reduceMotion ? nil : .easeOut) { proxy.scrollTo(Self.topId, anchor: .top) }
                                    }
                                }
                                if appState.content.showsStaleContentNotice { StaleContentNotice() }
                            }
                            .padding(.horizontal, BryqoTheme.Spacing.xl)
                            .padding(.bottom, BryqoTheme.Spacing.xl)
                            .bryqoReadableWidth()
                        }
                    }
                }
                .background(BryqoTheme.background)
                .safeAreaInset(edge: .top, spacing: 0) {
                    if !dynamicTypeSize.isAccessibilitySize { header(trail) }
                }
                .toolbarVisibility(.hidden, for: .navigationBar)
                .learnRouteDestinations(appState: appState, router: router, cards: cards)
                .onChange(of: trail.currentTrackId) {
                    chosen = nil
                    proxy.scrollTo(Self.topId, anchor: .top)
                }
                .task {
                    _ = await appState.content.questions()
                    _ = await appState.content.challenges()
                }
                .task(id: isOnScreen) {
                    guard isOnScreen else { return }
                    await revealUnlockedLesson()
                }
            }
        }
        .sheet(isPresented: $showsNoHearts) { NoHeartsSheet(appState: appState) }
        .fullScreenCover(isPresented: $showsTrackMap) {
            TrackMapView(tracks: trail.tracks, currentTrackId: trail.currentTrackId) { appState.selectTrack($0) }
        }
    }

    private var isOnScreen: Bool { router.learnPath.isEmpty && router.selectedTab == .learn }

    // MARK: - River

    /// The lesson tapped or, while a new one waits to be revealed, the one that opened it.
    private func stop(in trail: LearnTrail) -> TrailStop? {
        if let chosen, let unit = trail.units.first(where: { $0.id == chosen.unitId }),
           unit.unit.lessons.indices.contains(chosen.index) {
            return chosen
        }
        return appState.justUnlockedLessonId.flatMap(trail.stopBefore) ?? trail.currentStop
    }

    @ViewBuilder
    private func header(_ trail: LearnTrail) -> some View {
        if let track = trail.currentTrack {
            TrackHeader(
                title: track.title, xp: appState.progress.xp,
                onTap: trail.canSwitchTrack ? { showsTrackMap = true } : nil
            )
        }
    }

    private func river(_ unit: TrailUnit, _ stop: TrailStop) -> some View {
        VStack(spacing: 0) {
            BryqoAdaptiveStack(verticalAlignment: .firstTextBaseline, spacing: BryqoTheme.Spacing.md) {
                Text("Unidade \(unit.number), \(unit.unit.title)")
                    .foregroundStyle(BryqoTheme.textSecondary)
                    .frame(maxWidth: .infinity, alignment: .leading)
                Text(verbatim: "\(unit.completedLessons) / \(unit.unit.lessons.count)")
                    .fontWeight(.bold)
                    .monospacedDigit()
                    .foregroundStyle(BryqoTheme.success)
                    .fixedSize()
                    .accessibilityLabel("\(unit.completedLessons) de \(unit.unit.lessons.count) lições concluídas")
            }
            .font(.subheadline)
            .padding(.horizontal, BryqoTheme.Spacing.xl)
            .padding(.top, BryqoTheme.Spacing.sm)
            .bryqoReadableWidth()

            LessonRiver(
                unit: unit, selectedIndex: stop.index, unrevealedLessonId: appState.justUnlockedLessonId
            ) { index in
                chosen = TrailStop(unitId: unit.id, index: index)
            }
            // Another unit is another stretch of the river: Brix doesn't hop across.
            .id(unit.id)
            .transition(.opacity)
        }
    }

    // MARK: - Chosen lesson

    private func lesson(_ unit: TrailUnit, _ stop: TrailStop) -> some View {
        let lesson = unit.unit.lessons[stop.index]
        let isHidden = lesson.id == appState.justUnlockedLessonId
        return ChosenLesson(
            number: stop.index + 1, lesson: lesson, status: isHidden ? .locked : unit.lessonStatuses[stop.index]
        ) { open(lesson) }
            .matchedTransitionSource(id: lesson.id, in: cards)
    }

    private func open(_ lesson: Lesson) {
        if appState.progress.hearts == 0 {
            showsNoHearts = true
        } else {
            router.learnPath.append(.lesson(lesson))
        }
    }

    // MARK: - Below

    @ViewBuilder
    private var today: some View {
        let training = appState.trainingStatus
        if training != .unavailable {
            TrainingRow(status: training)
            BryqoDivider()
        }
        if appState.dueReviewCount > 0 {
            NavigationLink(value: LearnRoute.review) {
                ReviewRow(count: appState.dueReviewCount)
            }
            .buttonStyle(PressScaleButtonStyle())
        }
        let workshop = appState.workshop
        if !workshop.items.isEmpty {
            WorkshopRow(workshop: workshop)
            BryqoDivider()
        }
    }

    /// What comes next first; the units already done stay at the end, to look back.
    private func otherUnits(_ trail: LearnTrail, shown: String, onOpen: @escaping (String) -> Void) -> some View {
        let others = trail.units.filter { $0.id != shown }
        let sorted = others.filter { $0.status != .completed } + others.filter { $0.status == .completed }
        return ForEach(sorted) { unit in
            if unit.id != sorted.first?.id { BryqoDivider() }
            UnitRow(unit: unit, previousTitle: trail.unitBefore(unit)?.unit.title) { onOpen(unit.id) }
        }
    }

    private func show(_ unitId: String, in trail: LearnTrail) {
        guard let unit = trail.units.first(where: { $0.id == unitId }) else { return }
        withAnimation(reduceMotion ? nil : .easeInOut(duration: 0.3)) {
            chosen = TrailStop(unitId: unitId, index: unit.currentIndex ?? 0)
        }
    }

    /// Plays the unlock that the last completion caused, now that the river is on screen: the water
    /// lights up to the new lesson and Brix hops onto it.
    private func revealUnlockedLesson() async {
        guard let id = appState.justUnlockedLessonId else { return }
        try? await Task.sleep(for: .milliseconds(600))
        guard !Task.isCancelled else { return }
        withAnimation(reduceMotion ? nil : .easeInOut(duration: 0.5)) {
            _ = appState.takeJustUnlockedLesson()
            chosen = nil
        }
        if let title = appState.lesson(for: id)?.title {
            AccessibilityNotification.Announcement("\(title) desbloqueada").post()
        }
    }
}

/// What the lesson is about and its button, with nothing around them.
private struct ChosenLesson: View {
    let number: Int
    let lesson: Lesson
    let status: LessonStatus
    let onStart: () -> Void

    var body: some View {
        VStack(alignment: .leading, spacing: BryqoTheme.Spacing.md) {
            BryqoAdaptiveStack(verticalAlignment: .firstTextBaseline, spacing: BryqoTheme.Spacing.md) {
                Text("Lição \(number), \(lesson.estimatedMinutes) min")
                    .foregroundStyle(BryqoTheme.textSecondary)
                    .frame(maxWidth: .infinity, alignment: .leading)
                Text(status == .completed ? "Concluída" : "+\(lesson.xpReward) XP")
                    .fontWeight(.bold)
                    .monospacedDigit()
                    .foregroundStyle(status == .completed ? BryqoTheme.success : BryqoTheme.sun)
                    .fixedSize()
            }
            .font(.subheadline)
            VStack(alignment: .leading, spacing: BryqoTheme.Spacing.sm) {
                BryqoTopicTitle(title: lesson.title)
                Text(lesson.subtitle)
                    .font(.body)
                    .foregroundStyle(BryqoTheme.textSecondary)
                    .fixedSize(horizontal: false, vertical: true)
            }
            BryqoPrimaryButton(
                title: status == .completed ? "Refazer lição" : "Começar lição",
                state: status == .locked ? .disabled(missing: "Conclua a lição anterior") : .normal,
                action: onStart
            )
            .padding(.top, BryqoTheme.Spacing.xs)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
    }
}

/// The only network problem the learner ever sees: a week without reaching the server.
private struct StaleContentNotice: View {
    var body: some View {
        Label(
            "Conecte-se à internet para receber lições novas. Você pode continuar estudando normalmente.",
            systemImage: "wifi.exclamationmark"
        )
        .font(.subheadline)
        .foregroundStyle(BryqoTheme.textSecondary)
        .frame(maxWidth: .infinity, alignment: .leading)
    }
}

private struct ReviewRow: View {
    let count: Int

    var body: some View {
        VStack(spacing: 0) {
            BryqoRow(
                title: count == 1 ? "1 revisão para hoje" : "\(count) revisões para hoje",
                detail: "Revise agora para não esquecer o que aprendeu."
            ) {
                Image(systemName: "arrow.triangle.2.circlepath")
                    .font(.title3.weight(.semibold))
                    .foregroundStyle(BryqoTheme.river)
                    .accessibilityHidden(true)
            }
            BryqoDivider()
        }
    }
}

#Preview {
    LearnView(appState: BryqoAppState(inMemory: true), router: AppRouter())
}

import BryqoDomain
import SwiftUI

struct LearnView: View {
    let appState: BryqoAppState
    @Bindable var router: AppRouter

    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @Environment(\.dynamicTypeSize) private var dynamicTypeSize
    @Namespace private var cards
    @State private var showsTrackMap = false
    @State private var showsNoHearts = false
    @State private var showsLockedHint = false
    /// Finished units are folded; these are the ones the learner opened to look back.
    @State private var expandedUnitIds: Set<String> = []
    /// The track already scrolled to its active unit: coming back from a lesson keeps the place.
    @State private var positionedTrackId: String?

    /// Where today's cards are; the trail opens there.
    private static let todayId = "today"

    private var trail: LearnTrail { appState.learnTrail }

    var body: some View {
        let trail = trail
        NavigationStack(path: $router.learnPath) {
            ScrollViewReader { proxy in
                ScrollView {
                    VStack(spacing: BryqoTheme.Spacing.lg) {
                        // At the accessibility sizes a fixed header would take half the screen.
                        if dynamicTypeSize.isAccessibilitySize {
                            trackHeader(trail).padding(.horizontal, -BryqoTheme.Spacing.xl)
                        }
                        if appState.content.showsStaleContentNotice {
                            StaleContentNotice()
                        }
                        ForEach(trail.units) { unit in
                            // What to do today stays with the active unit: at the top it would scroll away.
                            if unit.id == trail.activeUnitId ?? trail.units.first?.id {
                                VStack(spacing: BryqoTheme.Spacing.lg) {
                                    today
                                    section(for: unit)
                                }
                                .id(Self.todayId)
                            } else {
                                section(for: unit)
                            }
                        }
                    }
                    .padding(.horizontal, BryqoTheme.Spacing.xl)
                    .bryqoReadableWidth()
                }
                // Margins, not padding: scrolling to a card keeps the air above it.
                .contentMargins(.vertical, BryqoTheme.Spacing.lg, for: .scrollContent)
                .background(BryqoTheme.background)
                .safeAreaInset(edge: .top, spacing: 0) {
                    if !dynamicTypeSize.isAccessibilitySize { trackHeader(trail) }
                }
                .overlay(alignment: .bottom) { lockedHint }
                .toolbarVisibility(.hidden, for: .navigationBar)
                .learnRouteDestinations(appState: appState, cards: cards)
                .onAppear { showActiveUnit(proxy) }
                .onChange(of: trail.currentTrackId) { showActiveUnit(proxy) }
                .task(id: router.learnPath.isEmpty) {
                    guard router.learnPath.isEmpty else { return }
                    await revealUnlockedLesson(proxy)
                }
            }
        }
        .sheet(isPresented: $showsNoHearts) { NoHeartsSheet(appState: appState) }
        .fullScreenCover(isPresented: $showsTrackMap) {
            TrackMapView(tracks: trail.tracks, currentTrackId: trail.currentTrackId) { appState.selectTrack($0) }
        }
    }

    // MARK: - Trail

    @ViewBuilder
    private func trackHeader(_ trail: LearnTrail) -> some View {
        if let track = trail.currentTrack, trail.canSwitchTrack {
            TrackHeader(track: track, tracks: trail.tracks) { showsTrackMap = true }
        }
    }

    @ViewBuilder
    private var today: some View {
        if appState.dueReviewCount > 0 {
            NavigationLink(value: LearnRoute.review) {
                ReviewCard(count: appState.dueReviewCount)
            }
            .buttonStyle(PressScaleButtonStyle())
        }
    }

    @ViewBuilder
    private func section(for unit: TrailUnit) -> some View {
        switch unit.status {
        case .locked:
            LockedUnitCard(unit: unit)
        case .active:
            UnitCard(unit: unit)
            path(for: unit)
        case .completed:
            let isExpanded = expandedUnitIds.contains(unit.id)
            UnitCard(unit: unit, isExpanded: isExpanded) {
                withAnimation(reduceMotion ? nil : .spring(response: 0.4, dampingFraction: 0.85)) {
                    if isExpanded { expandedUnitIds.remove(unit.id) } else { expandedUnitIds.insert(unit.id) }
                }
            }
            if isExpanded {
                path(for: unit).transition(.opacity)
            }
        }
    }

    private func path(for unit: TrailUnit) -> some View {
        LessonPathView(unit: unit, unrevealedLessonId: appState.justUnlockedLessonId, cards: cards, onOpen: open) {
            showLockedHint()
        }
        .padding(.vertical, BryqoTheme.Spacing.md)
    }

    private func open(_ lesson: Lesson) {
        if appState.progress.hearts == 0 {
            showsNoHearts = true
        } else {
            router.learnPath.append(.lesson(lesson))
        }
    }

    /// Each track opens on its own active unit, without inheriting the previous one's scroll.
    private func showActiveUnit(_ proxy: ScrollViewProxy) {
        let trail = trail
        guard positionedTrackId != trail.currentTrackId else { return }
        let isFirstTime = positionedTrackId == nil
        positionedTrackId = trail.currentTrackId
        guard let active = trail.activeUnitId, active != trail.units.first?.id else {
            // The trail already opens at the top; only switching tracks has to go back there.
            if !isFirstTime, let first = trail.units.first { proxy.scrollTo(first.id, anchor: .top) }
            return
        }
        proxy.scrollTo(Self.todayId, anchor: .top)
    }

    /// Plays the unlock that the last completion caused, now that the trail is on screen: it scrolls
    /// to the lesson, the road grows into it and the lock turns into a star.
    private func revealUnlockedLesson(_ proxy: ScrollViewProxy) async {
        guard let id = appState.justUnlockedLessonId else { return }
        try? await Task.sleep(for: .milliseconds(450))
        guard !Task.isCancelled else { return }
        withAnimation(reduceMotion ? nil : .spring(response: 0.6, dampingFraction: 0.8)) {
            proxy.scrollTo(id, anchor: .center)
        }
        if !reduceMotion {
            try? await Task.sleep(for: .milliseconds(350))
        }
        withAnimation(reduceMotion ? nil : .spring(response: 0.55, dampingFraction: 0.62)) {
            _ = appState.takeJustUnlockedLesson()
        }
        if let title = appState.lesson(for: id)?.title {
            AccessibilityNotification.Announcement("\(title) desbloqueada").post()
        }
    }

    // MARK: - Locked hint

    @ViewBuilder
    private var lockedHint: some View {
        if showsLockedHint {
            Label("Conclua a lição anterior para desbloquear", systemImage: "lock.fill")
                .font(.subheadline.weight(.semibold))
                .foregroundStyle(BryqoTheme.textPrimary)
                .padding(.horizontal, BryqoTheme.Spacing.xl)
                .padding(.vertical, BryqoTheme.Spacing.md)
                .background(BryqoTheme.elevatedSurface, in: .rect(cornerRadius: BryqoTheme.Radius.button))
                .padding(BryqoTheme.Spacing.xl)
                .transition(.move(edge: .bottom).combined(with: .opacity))
        }
    }

    private func showLockedHint() {
        AccessibilityNotification.Announcement("Conclua a lição anterior para desbloquear").post()
        guard !showsLockedHint else { return }
        withAnimation(.easeOut(duration: 0.25)) { showsLockedHint = true }
        Task {
            try? await Task.sleep(for: .seconds(2.4))
            withAnimation(.easeOut(duration: 0.25)) { showsLockedHint = false }
        }
    }
}

// MARK: - Cards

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
        .bryqoCard()
    }
}

private struct ReviewCard: View {
    let count: Int

    var body: some View {
        BryqoAdaptiveStack(spacing: 14) {
            Image(systemName: "arrow.triangle.2.circlepath")
                .font(.title3.weight(.semibold))
                .foregroundStyle(BryqoTheme.river)
                .frame(width: 44, height: 44)
                .background(BryqoTheme.river.opacity(0.16), in: .circle)
                // The circle doesn't grow with the text, so its icon doesn't either.
                .dynamicTypeSize(...DynamicTypeSize.xLarge)
                .accessibilityHidden(true)
            VStack(alignment: .leading, spacing: 2) {
                Text(count == 1 ? "1 revisão para hoje" : "\(count) revisões para hoje")
                    .font(.headline)
                    .foregroundStyle(BryqoTheme.textPrimary)
                Text("Revise agora para não esquecer o que aprendeu.")
                    .font(.subheadline)
                    .foregroundStyle(BryqoTheme.textSecondary)
            }
            .multilineTextAlignment(.leading)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .bryqoCard(border: BryqoTheme.river.opacity(0.45))
    }
}

#Preview {
    LearnView(appState: BryqoAppState(inMemory: true), router: AppRouter())
}

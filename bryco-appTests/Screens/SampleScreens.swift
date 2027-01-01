import BryqoDomain
import SwiftUI
@testable import bryco_app

/// Each screen with a sample person who has studied for a while. Nothing is saved.
@MainActor
struct SampleScreens {
    let appState: BryqoAppState
    private let router = AppRouter()

    init(name: String = "Jenni", streakDays: Int = 12) async {
        appState = BryqoAppState(inMemory: true, cloudStore: SampleCloudStore(), signedInUID: { SampleAccount.uid })
        appState.profileAccount = SampleAccount()
        appState.subscriptionStore = SampleSubscriptionStore(situation: nil)
        appState.ageCheck = .adult
        appState.requiresAccount = false
        appState.completeOnboarding(
            displayName: name, experience: .neverCoded, goal: .solidFoundation, dailyGoal: .regular
        )
        appState.content.units.flatMap(\.lessons).prefix(6).forEach { appState.completeLesson($0) }
        appState.progress.streakDays = streakDays
        appState.progress.activityDates = Set((0..<streakDays).map { appState.today.adding(days: -$0) })
        appState.progress.earnedAchievementIds.formUnion(["streak_3", "streak_7"])
        appState.pendingStreakMilestone = nil
        // The workshop reads them from memory.
        _ = await appState.content.challenges()
    }

    var nextLesson: Lesson {
        let lessons = appState.content.units.flatMap(\.lessons)
        return lessons.first { !appState.isLessonCompleted($0) } ?? lessons[0]
    }

    @ViewBuilder
    func view(_ screen: ScreenCaptureTests.Screen) -> some View {
        switch screen {
        case .age: AgeView(appState: appState)
        case .onboarding: OnboardingView(appState: appState, onSignIn: {})
        case .entry: entry
        case .paywall: paywall
        case .tabs: MainTabView(appState: appState)
        case .valley: ValleyView(appState: appState, router: router)
        case .lesson: LessonView(appState: appState, lesson: nextLesson, onShowValley: {})
        case .done: LessonCompletionView(outcome: outcome, onContinue: {}, onShowValley: {})
            .background(BryqoTheme.background)
        case .training: PracticeView(appState: appState, kind: .training, router: router)
        case .workshop: pushed(.workshop)
        case .challenge: pushed(.challenge("busca-binaria"))
        case .review: pushed(.review)
        case .backpack: BackpackView(appState: appState, router: router)
        case .achievements: AchievementsView(appState: appState)
        case .profile: ProfileView(appState: appState)
        case .reminder: ReminderOfferSheet(streakDays: 1, onAccept: {})
            .background(BryqoTheme.surface)
        case .update: AppUpdateSheet(release: .sample)
            .background(BryqoTheme.surface)
        }
    }

    private func pushed(_ route: LearnRoute) -> some View {
        router.learnPath = [route]
        return LearnView(appState: appState, router: router)
    }

    private var entry: some View {
        EntryView(model: EntryModel(
            account: appState.authManager, displayName: nil, defaults: appState.defaults,
            syncWithCloud: {}, onSignedIn: {}
        ))
    }

    private var paywall: some View {
        appState.subscriptionStore = SampleSubscriptionStore(situation: "inactive")
        return PaywallView(appState: appState)
    }

    private var outcome: LessonOutcome {
        let lesson = nextLesson
        func work() -> ValleyProject? {
            ValleyProject.containing(
                lessonId: lesson.id, units: appState.content.units, completed: appState.progress.completedLessonIds
            )
        }
        let before = work()
        appState.completeLesson(lesson)
        return LessonOutcome(
            lesson: lesson, mode: .learn, xp: lesson.xpReward, correctCount: lesson.questionCount,
            streakDays: appState.progress.streakDays, before: before, after: work()
        )
    }
}

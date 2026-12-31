import BryqoDomain
import SwiftUI

/// Every screen that can be pushed onto the Learn, Valley or Backpack navigation stacks.
enum LearnRoute: Hashable {
    case lesson(Lesson)
    case review
    case reviewSchedule
    /// Questions about the lesson's concept.
    case reviewLesson(Lesson)
    case training
    case workshop
    case challenge(String)
    case notes(UnitNotes)

    /// Focused, full-screen flows: the tab bar hides while one is on top.
    var isFocused: Bool {
        switch self {
        case .lesson, .reviewLesson, .training, .challenge: true
        case .review, .reviewSchedule, .workshop, .notes: false
        }
    }
}

extension View {
    /// Registers the destination for every `LearnRoute`, so any stack that holds
    /// `[LearnRoute]` can push lessons, practice and the workshop.
    /// A lesson or a challenge grows out of the row or map node with its id in `cards`.
    func learnRouteDestinations(appState: BryqoAppState, router: AppRouter, cards: Namespace.ID) -> some View {
        navigationDestination(for: LearnRoute.self) { route in
            switch route {
            case .lesson(let lesson):
                LessonView(appState: appState, lesson: lesson, onShowValley: router.showValley)
                    .navigationTransition(.zoom(sourceID: lesson.id, in: cards))
            case .review:
                ReviewView(appState: appState) { router.push(.reviewLesson($0)) }
            case .reviewSchedule:
                ReviewScheduleView(appState: appState)
            case .reviewLesson(let lesson):
                PracticeView(appState: appState, kind: .review(lesson), router: router)
            case .training:
                PracticeView(appState: appState, kind: .training, router: router)
            case .workshop:
                WorkshopView(appState: appState, cards: cards)
            case .challenge(let id):
                ChallengeScreen(appState: appState, challengeId: id)
                    .navigationTransition(.zoom(sourceID: id, in: cards))
            case .notes(let unit):
                NotesView(unit: unit)
            }
        }
    }
}

import BryqoDomain
import SwiftUI

/// Every screen that can be pushed onto the Learn, Valley or Backpack navigation stacks.
enum LearnRoute: Hashable {
    case lesson(Lesson)
    case review
    case reviewSchedule
    case reviewLesson(Lesson)
    case notes(UnitNotes)

    /// Lessons are focused, full-screen flows: the tab bar hides while one is on top.
    var isLesson: Bool {
        switch self {
        case .lesson, .reviewLesson: true
        case .review, .reviewSchedule, .notes: false
        }
    }
}

extension View {
    /// Registers the destination for every `LearnRoute`, so any stack that holds
    /// `[LearnRoute]` can push lessons and the review hub.
    /// A lesson grows out of the card or map node with its id in `cards`.
    func learnRouteDestinations(appState: BryqoAppState, router: AppRouter, cards: Namespace.ID) -> some View {
        navigationDestination(for: LearnRoute.self) { route in
            switch route {
            case .lesson(let lesson):
                LessonView(appState: appState, lesson: lesson, onShowValley: router.showValley)
                    .navigationTransition(.zoom(sourceID: lesson.id, in: cards))
            case .review:
                ReviewView(appState: appState)
            case .reviewSchedule:
                ReviewScheduleView(appState: appState)
            case .reviewLesson(let lesson):
                LessonView(appState: appState, lesson: lesson, mode: .review, onShowValley: router.showValley)
            case .notes(let unit):
                NotesView(unit: unit)
            }
        }
    }
}

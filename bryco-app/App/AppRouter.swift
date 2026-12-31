import BryqoDomain
import Foundation
import Observation

/// Navigation state for the whole tab interface. Living outside the views means each tab
/// keeps its stack when the user switches tabs, and deep links can drive navigation.
@Observable
final class AppRouter {
    var selectedTab: BryqoTab = .learn
    var learnPath: [LearnRoute] = []
    var valleyPath: [LearnRoute] = []
    var backpackPath: [LearnRoute] = []

    /// True while a lesson, a practice or a challenge is the top screen of the visible tab.
    var hidesTabBar: Bool {
        visiblePath.last?.isFocused ?? false
    }

    private var visiblePath: [LearnRoute] {
        get {
            switch selectedTab {
            case .learn: learnPath
            case .valley: valleyPath
            case .backpack: backpackPath
            case .achievements, .profile: []
            }
        }
        set {
            switch selectedTab {
            case .learn: learnPath = newValue
            case .valley: valleyPath = newValue
            case .backpack: backpackPath = newValue
            case .achievements, .profile: break
            }
        }
    }

    func push(_ route: LearnRoute) {
        visiblePath.append(route)
    }

    /// Swaps the screen on top for another one: going back skips the one that was there.
    func replaceTop(with route: LearnRoute) {
        guard !visiblePath.isEmpty else { return }
        visiblePath[visiblePath.count - 1] = route
    }

    /// Leaves the lesson just finished and goes to the valley, at its first screen.
    func showValley() {
        switch selectedTab {
        case .learn: learnPath = []
        case .backpack: backpackPath = []
        case .valley, .achievements, .profile: break
        }
        valleyPath = []
        selectedTab = .valley
    }

    func open(_ deepLink: BryqoDeepLink) {
        selectedTab = .learn
        switch deepLink {
        case .learn:
            learnPath = []
        case .review:
            learnPath = [.review]
        }
    }

    /// Opens a URL the app was launched with; anything unrecognized is ignored.
    func handle(_ url: URL) {
        guard let deepLink = BryqoDeepLink(url: url) else { return }
        open(deepLink)
    }
}

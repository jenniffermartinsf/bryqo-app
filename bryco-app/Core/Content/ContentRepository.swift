import BryqoDomain
import Foundation
import Observation

/// Where the app's lessons, questions and challenges come from. Each file updates by itself: see
/// `RemoteContent`.
@Observable
final class ContentRepository {
    /// How long without reaching the server before the user is told content may be outdated.
    static let staleAfter: TimeInterval = 7 * 24 * 60 * 60

    @ObservationIgnored private let catalog: RemoteContent<LessonCatalog>
    @ObservationIgnored private let questionSet: RemoteContent<QuestionSet>
    @ObservationIgnored private let challengeSet: RemoteContent<ChallengeSet>
    @ObservationIgnored private let environment: ContentEnvironment
    @ObservationIgnored private let firstLaunch: Date
    private var lastSuccessfulCheck: Date?

    init(environment: ContentEnvironment = ContentEnvironment()) {
        self.environment = environment
        catalog = RemoteContent(environment: environment)
        questionSet = RemoteContent(environment: environment)
        challengeSet = RemoteContent(environment: environment)
        firstLaunch = environment.cache.firstLaunch(default: environment.now())
        lastSuccessfulCheck = environment.cache.lastSuccessfulCheck
        _ = catalog.loadNow()
    }

    var units: [LearningUnit] { catalog.current?.units ?? [] }

    func lesson(for id: String) -> Lesson? {
        units.lazy.flatMap(\.lessons).first { $0.id == id }
    }

    /// Empty until `questions()` and `challenges()` load them; then views follow every update.
    var loadedQuestions: [PracticeQuestion] { questionSet.current?.questions ?? [] }
    var loadedChallenges: [Challenge] { challengeSet.current?.challenges ?? [] }

    func questions() async -> [PracticeQuestion] { await questionSet.load().questions }
    func challenges() async -> [Challenge] { await challengeSet.load().challenges }

    /// True when the server hasn't been reached for a week: the only failure the user sees,
    /// as a gentle hint that new lessons need a connection.
    var showsStaleContentNotice: Bool {
        environment.now().timeIntervalSince(lastSuccessfulCheck ?? firstLaunch) > Self.staleAfter
    }

    func refresh() async {
        async let questions = questionSet.refresh()
        async let challenges = challengeSet.refresh()
        if await catalog.refresh() { recordSuccessfulCheck() }
        _ = await (questions, challenges)
    }

    func connectionRestored() async {
        async let questions = questionSet.connectionRestored()
        async let challenges = challengeSet.connectionRestored()
        if await catalog.connectionRestored() { recordSuccessfulCheck() }
        _ = await (questions, challenges)
    }

    private func recordSuccessfulCheck() {
        let checkedAt = environment.now()
        lastSuccessfulCheck = checkedAt
        environment.cache.saveLastSuccessfulCheck(checkedAt)
    }
}

import BryqoDomain
import Foundation
import Testing
@testable import bryco_app

@MainActor
@Suite("User document")
struct UserDocumentTests {
    private let zone = TimeZone(identifier: "America/Sao_Paulo")!
    private let now = Date(timeIntervalSince1970: 1_797_339_600)
    private let day = CalendarDay(iso: "2026-12-14")!

    private var state: UserState {
        UserState(
            profile: OnboardingProfile(displayName: "Jenni", experience: "learning", goal: "interviews",
                                       dailyGoalMinutes: 10, accountCreatedDate: Date(timeIntervalSince1970: 1_795_176_000)),
            progress: UserProgress(
                completedLessonIds: ["l2", "l1"], xp: 115, streakDays: 3, hearts: 4, lastActivityDate: day,
                earnedAchievementIds: ["first_lesson"], dailyXpEarned: 20,
                heartsUpdatedAt: Date(timeIntervalSince1970: 1_797_278_400), activityDates: [day], xpByDate: [day: 20]
            )
        )
    }

    private let review = ReviewState(
        lessonId: "l1", repetitions: 2, easeFactor: 2.6, intervalDays: 6,
        lastReviewedAt: Date(timeIntervalSince1970: 1_797_278_400), nextReviewAt: Date(timeIntervalSince1970: 1_797_796_800)
    )

    /// The fields `firestore.rules` accepts: any other refuses the whole document.
    private func allowedFields() throws -> Set<String> {
        let rules = try String(contentsOf: URL(filePath: #filePath).deletingLastPathComponent()
            .deletingLastPathComponent().deletingLastPathComponent().appending(path: "firestore.rules"), encoding: .utf8)
        let start = try #require(rules.range(of: "hasOnly(["))
        let end = try #require(rules.range(of: "]", range: start.upperBound..<rules.endIndex))
        return Set(rules[start.upperBound..<end.lowerBound].matches(of: /'(\w+)'/).map { String($0.1) })
    }

    @Test("Only fields the shared rules accept are written")
    func allowed() throws {
        var fields = UserDocument.encode(state, in: zone, now: now)
        #expect(fields["completedLessonIds"] as? [String] == ["l1", "l2"])
        for more in [UserDocument.encodeReviews([review]), UserDocument.encodeMastery(["l1": .apply]),
                     UserDocument.encodeSolvedChallenges(["a"])] {
            fields.merge(more) { $1 }
        }

        #expect(try Set(fields.keys).isSubset(of: allowedFields()))
    }

    @Test("A round trip keeps everything the cloud stores")
    func roundTrip() {
        let backup = CloudBackup(state: state, reviews: [review], mastery: ["l1": .understand, "l2": .interview],
                                 solvedChallengeIds: ["maior-de-dois", "busca-binaria"])
        var fields = UserDocument.encode(backup.state, in: zone, now: now)
        fields.merge(UserDocument.encodeReviews(backup.reviews)) { $1 }
        fields.merge(UserDocument.encodeMastery(backup.mastery)) { $1 }
        fields.merge(UserDocument.encodeSolvedChallenges(backup.solvedChallengeIds)) { $1 }

        #expect(UserDocument.decode(fields, in: zone) == backup)
    }

    @Test("The study day is written at noon, so it's the same day in any nearby time zone")
    func noon() throws {
        let written = try #require(UserDocument.encode(state, in: zone, now: now)["lastActivityDate"] as? Date)

        #expect(CalendarDay(written, in: try #require(TimeZone(identifier: "America/Manaus"))) == day)
    }

    @Test("Values outside the rules are limited before writing")
    func limits() {
        var big = state
        big.progress.hearts = 9
        big.progress.xp = 9_000_000
        big.progress.completedLessonIds = Set((1...600).map { "l\($0)" })
        big.profile?.displayName = String(repeating: "👨‍👩‍👧", count: 40)
        let fields = UserDocument.encode(big, in: zone, now: now)

        #expect(fields["hearts"] as? Int == 5)
        #expect(fields["xp"] as? Int == 1_000_000)
        #expect((fields["completedLessonIds"] as? [String])?.count == 500)
        #expect((fields["displayName"] as? String)?.unicodeScalars.count == 60)
    }

    @Test("Wrong types become the default, and no name means no profile")
    func wrongTypes() {
        let decoded = UserDocument.decode([
            "xp": "muito", "hearts": 50, "streakDays": -4, "completedLessonIds": ["l1", 3] as [Any],
            "mastery": ["l1": 2, "l2": 9, "l3": "3"] as [String: Any], "solvedChallengeIds": "x",
            "reviews": ["l1": ["repetitions": 2], "l2": "texto"] as [String: Any],
            "activityDates": ["2026-12-14", "ontem"], "xpByDate": ["2026-12-14": 20, "x": 5],
        ], in: zone)

        #expect(decoded.state.progress.xp == 0)
        #expect(decoded.state.progress.hearts == 5)
        #expect(decoded.state.progress.streakDays == 0)
        #expect(decoded.state.progress.completedLessonIds == ["l1"])
        #expect(decoded.state.progress.activityDates == [day])
        #expect(decoded.state.progress.xpByDate == [day: 20])
        #expect(decoded.state.profile == nil)
        #expect(decoded.mastery == ["l1": .apply])
        #expect(decoded.solvedChallengeIds.isEmpty)
        #expect(decoded.reviews.isEmpty)
    }

    @Test("A profile saved by an older iOS version comes back with codes")
    func oldTexts() {
        let decoded = UserDocument.decode(["displayName": "Ana", "experience": "Trabalho com dev", "goal": "Preencher lacunas"], in: zone)

        #expect(decoded.state.profile?.experience == "works_in_tech")
        #expect(decoded.state.profile?.goal == "fill_gaps")
        #expect(decoded.state.profile?.dailyGoalMinutes == 10)
    }
}

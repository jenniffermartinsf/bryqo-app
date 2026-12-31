import Foundation
import Testing
@testable import BryqoDomain

@Suite("Progress merge")
struct ProgressMergeTests {
    private let today = day("2026-12-11")
    private var yesterday: CalendarDay { today.adding(days: -1) }

    private func merge(_ local: UserProgress, _ remote: UserProgress) -> UserProgress {
        ProgressMerge.merge(local: UserState(progress: local), remote: UserState(progress: remote), today: today).progress
    }

    @Test("Numbers keep the highest value and collections are joined")
    func joining() {
        let merged = merge(
            UserProgress(completedLessonIds: ["a"], xp: 120, earnedMaterials: ["x"]),
            UserProgress(completedLessonIds: ["b"], xp: 80, earnedMaterials: ["x", "y"])
        )
        #expect(merged.xp == 120)
        #expect(merged.completedLessonIds == ["a", "b"])
        #expect(merged.earnedMaterials == ["x", "y"])
    }

    @Test("Study history and XP per day are joined")
    func history() {
        let merged = merge(
            UserProgress(activityDates: [today], xpByDate: [today: 30, yesterday: 5]),
            UserProgress(activityDates: [yesterday], xpByDate: [today: 20, yesterday: 15])
        )
        #expect(merged.activityDates == [yesterday, today])
        #expect(merged.xpByDate == [today: 30, yesterday: 15])
    }

    @Test("Hearts from the cloud are clamped", arguments: [(99, 5), (-3, 0)])
    func hearts(remote: Int, expected: Int) {
        #expect(merge(UserProgress(), UserProgress(hearts: remote)).hearts == expected)
    }

    @Test("Daily XP from the cloud counts only when it's from today")
    func dailyXp() {
        let local = UserProgress(dailyXpEarned: 10)
        #expect(merge(local, UserProgress(lastActivityDate: today, dailyXpEarned: 30)).dailyXpEarned == 30)
        #expect(merge(local, UserProgress(lastActivityDate: yesterday, dailyXpEarned: 30)).dailyXpEarned == 10)
    }
}

@Suite("Account sync")
struct AccountSyncTests {
    private let now = at("2026-12-15", 10)

    private func state(_ name: String?, xp: Int, lessons: Set<String>) -> UserState {
        UserState(
            profile: name.map {
                OnboardingProfile(displayName: $0, experience: "learning", goal: "interviews", dailyGoalMinutes: 10,
                                  accountCreatedDate: at("2026-11-20", 12))
            },
            progress: UserProgress(completedLessonIds: lessons, xp: xp)
        )
    }

    private var local: LearnerData { LearnerData(state: state("Jenni", xp: 100, lessons: ["l1"])) }

    private func reconcile(_ local: LearnerData, _ remote: CloudBackup?, sameOwner: Bool = true) -> LearnerData {
        AccountSync.reconcile(local: local, remote: remote, isSameOwner: sameOwner,
                              today: CalendarDay(now, in: saoPaulo), now: now)
    }

    private func review(_ lesson: String, _ reviewed: String, interval: Int) -> ReviewState {
        ReviewState(lessonId: lesson, intervalDays: interval, lastReviewedAt: at(reviewed, 10),
                    nextReviewAt: at(reviewed, 10) + Double(interval) * 86_400)
    }

    @Test("The same account adds both sides, and the device's name wins")
    func sameAccount() {
        let merged = reconcile(local, CloudBackup(state: state("Nuvem", xp: 250, lessons: ["l2"]))).state
        #expect(merged.progress.xp == 250)
        #expect(merged.progress.completedLessonIds == ["l1", "l2"])
        #expect(merged.profile?.displayName == "Jenni")
    }

    @Test("A first backup keeps what the device has")
    func firstBackup() {
        #expect(reconcile(local, nil) == local)
    }

    @Test("Another account never receives the data of who signed out")
    func anotherAccount() {
        var local = local
        local.reviews = [review("l1", "2026-12-14", interval: 6)]
        local.mastery = ["l1": .apply]
        local.challenges = ["c1": ChallengeProgress(challengeId: "c1", solvedAt: now)]
        let hers = CloudBackup(
            state: state("Bia", xp: 30, lessons: ["l9"]), reviews: [review("l9", "2026-12-01", interval: 3)],
            mastery: ["l9": .understand], solvedChallengeIds: ["c9"]
        )
        let result = reconcile(local, hers, sameOwner: false)
        #expect(result.state.progress.xp == 30)
        #expect(result.state.progress.completedLessonIds == ["l9"])
        #expect(result.state.profile?.displayName == "Bia")
        #expect(result.reviews == hers.reviews)
        #expect(result.mastery == hers.mastery)
        #expect(Set(result.challenges.keys) == ["c9"])
        #expect(result.backup.solvedChallengeIds == ["c9"])
    }

    @Test("Another account without a backup starts from zero and keeps the device's profile")
    func anotherAccountWithoutBackup() {
        var local = local
        local.mastery = ["l1": .apply]
        let result = reconcile(local, nil, sameOwner: false)
        #expect(result.state.progress == UserProgress())
        #expect(result.state.profile?.displayName == "Jenni")
        #expect(result.mastery.isEmpty)
    }

    @Test("For each lesson the latest review wins")
    func reviews() {
        var local = local
        local.reviews = [review("l1", "2026-12-14", interval: 6), review("l2", "2026-12-12", interval: 1)]
        let remote = [
            review("l1", "2026-12-11", interval: 1), review("l2", "2026-12-14", interval: 15),
            review("l3", "2026-12-10", interval: 1),
        ]
        #expect(reconcile(local, CloudBackup(reviews: remote)).reviews == [local.reviews[0], remote[1], remote[2]])
    }

    @Test("Mastery keeps the highest level of both sides")
    func mastery() {
        var local = local
        local.mastery = ["l1": .apply]
        let result = reconcile(local, CloudBackup(mastery: ["l1": .understand, "l2": .interview]))
        #expect(result.mastery == ["l1": .apply, "l2": .interview])
    }

    @Test("A challenge solved on any side is solved on both")
    func challenges() {
        let solvedHere = ChallengeProgress(challengeId: "c1", solvedAt: at("2026-12-14", 10))
        var local = local
        local.challenges = [
            "c1": solvedHere, "c2": ChallengeProgress(challengeId: "c2", failures: 3),
            "c3": ChallengeProgress(challengeId: "c3", failures: 1),
        ]
        let result = reconcile(local, CloudBackup(solvedChallengeIds: ["c1", "c2"]))
        #expect(result.challenges["c1"] == solvedHere)
        #expect(result.challenges["c2"]?.isSolved == true)
        #expect(result.challenges["c3"]?.failures == 1)
        #expect(result.backup.solvedChallengeIds == ["c1", "c2"])
    }
}

@Suite("Review state")
struct ReviewStateTests {
    @Test("Memory strength maps the ease factor to a percentage", arguments: [(2.8, 100), (2.5, 100), (1.9, 50), (1.3, 0)])
    func strength(ease: Double, expected: Int) {
        let review = ReviewState(lessonId: "l1", easeFactor: ease, lastReviewedAt: .distantPast, nextReviewAt: .distantPast)
        #expect(review.memoryStrength == expected)
    }
}

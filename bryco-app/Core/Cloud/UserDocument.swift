import BryqoDomain
import Foundation

/// The `users/{uid}` document, field by field as the Android app writes it and `firestore.rules`
/// accepts it: one field more, or one value out of range, and the whole write is refused.
nonisolated enum UserDocument {
    private static let maxIds = 500
    /// Ten years of study, below the limit of the rules.
    private static let maxDays = 3650
    private static let maxXp = 1_000_000
    private static let maxCount = 100_000
    private static let maxFreezes = 100
    private static let minutesInDay = 1440
    static let photoField = "photo"
    /// The limit of the rules. A profile photo is well below it.
    static let maxPhotoBytes = 300_000

    // MARK: - Writing

    static func encode(_ state: UserState, in timeZone: TimeZone, now: Date) -> [String: Any] {
        let progress = state.progress
        var fields: [String: Any] = [
            "xp": clamp(progress.xp, maxXp),
            "streakDays": clamp(progress.streakDays, maxCount),
            "hearts": clamp(progress.hearts, UserProgress.maxHearts),
            "heartsUpdatedAt": progress.heartsUpdatedAt,
            "completedLessonIds": Array(progress.completedLessonIds.sorted().prefix(maxIds)),
            "earnedMaterials": Array(progress.earnedMaterials.prefix(maxIds)),
            "earnedAchievementIds": Array(progress.earnedAchievementIds.sorted().prefix(maxIds)),
            "perfectLessonCount": clamp(progress.perfectLessonCount, maxCount),
            "streakFreezeCount": clamp(progress.streakFreezeCount, maxFreezes),
            "dailyMinutesStudied": clamp(progress.dailyMinutesStudied, minutesInDay),
            "dailyXpEarned": clamp(progress.dailyXpEarned, maxCount),
            "activityDates": progress.activityDates.sorted(by: >).prefix(maxDays).map(\.iso),
            "xpByDate": Dictionary(uniqueKeysWithValues: progress.xpByDate.sorted { $0.key > $1.key }
                .prefix(maxDays).map { ($0.key.iso, max(0, $0.value)) }),
            "updatedAt": now,
        ]
        // Noon: the same day in any nearby time zone, whichever app reads it.
        fields["lastActivityDate"] = progress.lastActivityDate?.date(atHour: 12, in: timeZone)
        if let profile = state.profile {
            fields["displayName"] = limited(profile.displayName, 60)
            fields["experience"] = limited(profile.experience, 60)
            fields["goal"] = limited(profile.goal, 120)
            fields["dailyGoalMinutes"] = clamp(profile.dailyGoalMinutes, minutesInDay)
            fields["accountCreatedDate"] = profile.accountCreatedDate
        }
        return fields
    }

    /// One map with every lesson, inside the same document: a single read brings everything.
    static func encodeReviews(_ reviews: [ReviewState]) -> [String: Any] {
        let entries = reviews.prefix(maxIds).map { review in
            (review.lessonId, [
                "repetitions": review.repetitions,
                "easeFactor": review.easeFactor,
                "intervalDays": review.intervalDays,
                "lastReviewedAt": review.lastReviewedAt,
                "nextReviewAt": review.nextReviewAt,
            ] as [String: Any])
        }
        return ["reviews": Dictionary(entries, uniquingKeysWith: { _, last in last })]
    }

    static func encodeMastery(_ mastery: [String: MasteryLevel]) -> [String: Any] {
        let entries = mastery.sorted { $0.key < $1.key }.prefix(maxIds).map { ($0.key, $0.value.rawValue) }
        return ["mastery": Dictionary(uniqueKeysWithValues: entries)]
    }

    static func encodeSolvedChallenges(_ ids: Set<String>) -> [String: Any] {
        ["solvedChallengeIds": Array(ids.sorted().prefix(maxIds))]
    }

    // MARK: - Reading

    /// What comes from the cloud is input like any other: a wrong type becomes the default value.
    static func decode(_ data: [String: Any], in timeZone: TimeZone) -> CloudBackup {
        CloudBackup(
            state: UserState(profile: profile(data), progress: progress(data, in: timeZone)),
            reviews: reviews(data),
            mastery: map(data["mastery"]).compactMapValues { int($0).flatMap(MasteryLevel.init) },
            solvedChallengeIds: Set(strings(data["solvedChallengeIds"]))
        )
    }

    private static func progress(_ data: [String: Any], in timeZone: TimeZone) -> UserProgress {
        func number(_ key: String, _ highest: Int, default missing: Int = 0) -> Int {
            clamp(int(data[key]) ?? missing, highest)
        }
        let xpByDate = map(data["xpByDate"]).compactMap { key, value -> (CalendarDay, Int)? in
            guard let day = CalendarDay(iso: key), let xp = int(value) else { return nil }
            return (day, clamp(xp, maxCount))
        }
        return UserProgress(
            completedLessonIds: Set(strings(data["completedLessonIds"])),
            xp: number("xp", maxXp),
            streakDays: number("streakDays", maxCount),
            earnedMaterials: strings(data["earnedMaterials"]),
            hearts: number("hearts", UserProgress.maxHearts, default: UserProgress.maxHearts),
            lastActivityDate: (data["lastActivityDate"] as? Date).map { CalendarDay($0, in: timeZone) },
            earnedAchievementIds: Set(strings(data["earnedAchievementIds"])),
            perfectLessonCount: number("perfectLessonCount", maxCount),
            streakFreezeCount: number("streakFreezeCount", maxFreezes, default: 1),
            dailyMinutesStudied: number("dailyMinutesStudied", minutesInDay),
            dailyXpEarned: number("dailyXpEarned", maxCount),
            heartsUpdatedAt: data["heartsUpdatedAt"] as? Date ?? Date(timeIntervalSince1970: 0),
            activityDates: Set(strings(data["activityDates"]).compactMap(CalendarDay.init(iso:))),
            xpByDate: Dictionary(xpByDate, uniquingKeysWith: max)
        )
    }

    /// Without a name there was no onboarding: the device asks, or uses the profile it has.
    private static func profile(_ data: [String: Any]) -> OnboardingProfile? {
        guard let name = data["displayName"] as? String,
              !name.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty else { return nil }
        return OnboardingProfile(
            displayName: name,
            experience: LegacyOnboardingChoice.experience(data["experience"] as? String ?? ""),
            goal: LegacyOnboardingChoice.goal(data["goal"] as? String ?? ""),
            dailyGoalMinutes: int(data["dailyGoalMinutes"]) ?? DailyGoal.regular.minutes,
            accountCreatedDate: data["accountCreatedDate"] as? Date ?? Date(timeIntervalSince1970: 0)
        )
    }

    /// A review without its dates doesn't say when to come back: it's left out.
    private static func reviews(_ data: [String: Any]) -> [ReviewState] {
        map(data["reviews"]).compactMap { lessonId, value in
            let review = map(value)
            guard let last = review["lastReviewedAt"] as? Date, let next = review["nextReviewAt"] as? Date else { return nil }
            let ease = (review["easeFactor"] as? NSNumber)?.doubleValue ?? 0
            return ReviewState(
                lessonId: lessonId,
                repetitions: clamp(int(review["repetitions"]) ?? 0, maxCount),
                easeFactor: ease >= SM2Scheduler.minEase ? ease : SM2Scheduler.defaultEase,
                intervalDays: clamp(int(review["intervalDays"]) ?? 0, maxCount),
                lastReviewedAt: last,
                nextReviewAt: next
            )
        }
    }

    // MARK: - Values

    private static func clamp(_ value: Int, _ highest: Int) -> Int { min(max(value, 0), highest) }

    /// The rules count Unicode scalars, not the characters on screen.
    private static func limited(_ text: String, _ length: Int) -> String {
        String(String.UnicodeScalarView(text.unicodeScalars.prefix(length)))
    }

    private static func int(_ value: Any?) -> Int? { (value as? NSNumber)?.intValue }
    private static func map(_ value: Any?) -> [String: Any] { value as? [String: Any] ?? [:] }
    private static func strings(_ value: Any?) -> [String] { (value as? [Any])?.compactMap { $0 as? String } ?? [] }
}

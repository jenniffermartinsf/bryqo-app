import BryqoDomain

/// An achievement and how much is left for it.
nonisolated struct Milestone: Identifiable, Equatable {
    let achievement: Achievement
    let isEarned: Bool
    let current: Int
    let target: Int

    var id: String { achievement.id }

    /// The earned ones first; the others follow in the catalog's order.
    static func list(progress: UserProgress) -> [Milestone] {
        let all = Achievement.all.map { achievement in
            let (current, target) = count(achievement.id, progress)
            return Milestone(
                achievement: achievement, isEarned: progress.earnedAchievementIds.contains(achievement.id),
                current: min(current, target), target: target
            )
        }
        return all.filter(\.isEarned) + all.filter { !$0.isEarned }
    }

    /// The same targets as `GamificationRules`.
    private static func count(_ id: String, _ progress: UserProgress) -> (current: Int, target: Int) {
        let lessons = progress.completedLessonIds.count
        return switch id {
        case "first_lesson": (lessons, 1)
        case "lessons_5": (lessons, 5)
        case "lessons_10": (lessons, 10)
        case "streak_3": (progress.streakDays, 3)
        case "streak_7": (progress.streakDays, 7)
        case "xp_100": (progress.xp, 100)
        case "xp_500": (progress.xp, 500)
        case "perfect": (progress.perfectLessonCount, 1)
        case "materials_5": (progress.earnedMaterials.count, 5)
        case "level_3": (Level(xp: progress.xp).number, 3)
        default: (0, 1)
        }
    }
}

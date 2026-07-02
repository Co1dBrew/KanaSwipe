import Foundation

struct StatsService {
    /// now 可注入：统计的“今天/昨天/连续天数”都以日历日界切分，
    /// 固定时钟才能确定性测试午夜边界（生产调用走默认值）。
    static func snapshot(store: LocalLearningStore, items: [LearningItem], moduleId: String, now: Date = Date()) -> StatsSnapshot {
        let calendar = Calendar.current
        let todayStart = calendar.startOfDay(for: now)
        let yesterdayStart = calendar.date(byAdding: .day, value: -1, to: todayStart) ?? todayStart

        let moduleAttempts = store.attempts.filter { $0.moduleId == moduleId }
        let todayAttempts = moduleAttempts.filter { $0.createdAt >= todayStart }
        let yesterdayAttempts = moduleAttempts.filter {
            $0.createdAt >= yesterdayStart && $0.createdAt < todayStart
        }

        // 仅统计当前练习范围内的假名，使各项指标与 totalItems 共用同一分母，
        // 否则练过两套假名后首页会出现“92/46”这类越界数字（PDM §9.3 / §17.3）。
        let scopedIds = Set(items.map(\.id))
        let progress = store.progress(moduleId: moduleId).filter { scopedIds.contains($0.itemId) }
        let mastered = progress.filter(\.isMastered).count
        let due = progress.filter { ($0.nextReviewAt ?? .distantPast) <= now }.count
        let mistakes = progress.filter { $0.wrongCount > 0 && !$0.isMastered }.count
        let topMistakes = progress
            .filter { $0.wrongCount > 0 }
            .sorted {
                if $0.wrongCount == $1.wrongCount {
                    return ($0.lastWrongAt ?? .distantPast) > ($1.lastWrongAt ?? .distantPast)
                }
                return $0.wrongCount > $1.wrongCount
            }
            .prefix(3)
            .map(\.itemId)

        return StatsSnapshot(
            todayCompleted: todayAttempts.count,
            todayCorrectRate: correctRate(todayAttempts),
            yesterdayCorrectRate: correctRate(yesterdayAttempts),
            streakDays: streakDays(from: moduleAttempts, now: now),
            totalAttempts: moduleAttempts.count,
            masteredCount: mastered,
            totalItems: items.count,
            dueReviewCount: due,
            mistakeCount: mistakes,
            averageResponseTimeMs: averageResponseTime(moduleAttempts),
            topMistakeItemIds: Array(topMistakes)
        )
    }

    private static func correctRate(_ attempts: [PracticeAttempt]) -> Double {
        guard !attempts.isEmpty else { return 0 }
        return Double(attempts.filter(\.isCorrect).count) / Double(attempts.count)
    }

    private static func averageResponseTime(_ attempts: [PracticeAttempt]) -> Int {
        guard !attempts.isEmpty else { return 0 }
        return attempts.reduce(0) { $0 + $1.responseTimeMs } / attempts.count
    }

    private static func streakDays(from attempts: [PracticeAttempt], now: Date) -> Int {
        guard !attempts.isEmpty else { return 0 }

        let calendar = Calendar.current
        let daysWithAttempts = Set(attempts.map { calendar.startOfDay(for: $0.createdAt) })
        var cursor = calendar.startOfDay(for: now)
        var streak = 0

        if !daysWithAttempts.contains(cursor) {
            cursor = calendar.date(byAdding: .day, value: -1, to: cursor) ?? cursor
        }

        while daysWithAttempts.contains(cursor) {
            streak += 1
            guard let previous = calendar.date(byAdding: .day, value: -1, to: cursor) else {
                break
            }
            cursor = previous
        }

        return streak
    }
}

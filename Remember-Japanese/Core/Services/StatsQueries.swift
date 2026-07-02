import Foundation

/// 统计页时间范围（PDM §10.14 按时间范围）。
enum StatsRange: String, CaseIterable, Identifiable {
    case week, month, all

    var id: String { rawValue }

    var title: String {
        switch self {
        case .week: return "最近 7 天"
        case .month: return "最近 30 天"
        case .all: return "全部"
        }
    }

    /// nil 表示不限时间。
    var days: Int? {
        switch self {
        case .week: return 7
        case .month: return 30
        case .all: return nil
        }
    }
}

/// 单日趋势点（PDM §10.14 最近 7 天趋势）。
struct DayTrendPoint: Hashable, Identifiable {
    let date: Date
    let total: Int
    let correct: Int

    var id: Date { date }
    var correctRate: Double { total > 0 ? Double(correct) / Double(total) : 0 }
}

/// 高频混淆项（PDM §10.14 高频混淆项）。
struct ConfusionStat: Hashable, Identifiable {
    let itemId: String
    let confusedWith: String
    let count: Int

    var id: String { "\(itemId)__\(confusedWith)" }
}

struct RangeSummary: Hashable {
    let totalAttempts: Int
    let correctRate: Double
    let averageResponseTimeMs: Int
}

/// 统计页查询（PDM §10.14）：全部按 `module_id` 过滤，可再按时间范围/练习模式细分。
/// 练习模式来自 `PracticeSession.sessionType`，通过 sessionId 关联答题记录。
extension StatsService {
    static func rangeAttempts(
        store: LocalLearningStore,
        moduleId: String,
        range: StatsRange,
        sessionType: SessionType?,
        now: Date = Date()
    ) -> [PracticeAttempt] {
        let calendar = Calendar.current
        let cutoff = range.days.map {
            calendar.date(byAdding: .day, value: -($0 - 1), to: calendar.startOfDay(for: now)) ?? .distantPast
        }
        let typeById = Dictionary(store.sessions.map { ($0.id, $0.sessionType) }, uniquingKeysWith: { first, _ in first })

        return store.attempts.filter { attempt in
            guard attempt.moduleId == moduleId else { return false }
            if let cutoff, attempt.createdAt < cutoff { return false }
            if let sessionType, typeById[attempt.sessionId] != sessionType { return false }
            return true
        }
    }

    static func rangeSummary(
        store: LocalLearningStore,
        moduleId: String,
        range: StatsRange,
        sessionType: SessionType?,
        now: Date = Date()
    ) -> RangeSummary {
        let attempts = rangeAttempts(store: store, moduleId: moduleId, range: range, sessionType: sessionType, now: now)
        guard !attempts.isEmpty else { return RangeSummary(totalAttempts: 0, correctRate: 0, averageResponseTimeMs: 0) }
        let correct = attempts.filter(\.isCorrect).count
        let avg = attempts.reduce(0) { $0 + $1.responseTimeMs } / attempts.count
        return RangeSummary(
            totalAttempts: attempts.count,
            correctRate: Double(correct) / Double(attempts.count),
            averageResponseTimeMs: avg
        )
    }

    static func weeklyTrend(
        store: LocalLearningStore,
        moduleId: String,
        sessionType: SessionType? = nil,
        now: Date = Date()
    ) -> [DayTrendPoint] {
        let calendar = Calendar.current
        let today = calendar.startOfDay(for: now)
        let typeById = Dictionary(store.sessions.map { ($0.id, $0.sessionType) }, uniquingKeysWith: { first, _ in first })
        let moduleAttempts = store.attempts.filter {
            $0.moduleId == moduleId && (sessionType == nil || typeById[$0.sessionId] == sessionType)
        }

        return (0..<7).reversed().map { offset in
            let day = calendar.date(byAdding: .day, value: -offset, to: today) ?? today
            let dayAttempts = moduleAttempts.filter { calendar.isDate($0.createdAt, inSameDayAs: day) }
            return DayTrendPoint(date: day, total: dayAttempts.count, correct: dayAttempts.filter(\.isCorrect).count)
        }
    }

    static func topConfusions(
        store: LocalLearningStore,
        moduleId: String,
        limit: Int = 5
    ) -> [ConfusionStat] {
        store.progress(moduleId: moduleId)
            .flatMap { progress in
                // 空键为历史脏数据（超时曾写入空串），不进入统计展示。
                progress.confusionMap
                    .filter { !$0.key.isEmpty }
                    .map { ConfusionStat(itemId: progress.itemId, confusedWith: $0.key, count: $0.value) }
            }
            .sorted { $0.count > $1.count }
            .prefix(limit)
            .map { $0 }
    }
}

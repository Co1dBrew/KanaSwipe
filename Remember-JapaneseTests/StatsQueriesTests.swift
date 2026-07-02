import XCTest
@testable import Remember_Japanese

/// 覆盖 PDM §10.14 统计查询：时间范围/练习模式过滤、7 天趋势、高频混淆、按 module_id 隔离。
final class StatsQueriesTests: XCTestCase {
    private let now = Fixture.date("2026-06-30T12:00:00Z")

    private func seed(_ store: LocalLearningStore, sessionId: String, sessionType: SessionType) {
        store.finishSession(PracticeSession(
            id: sessionId, userId: "u", moduleId: "kana_basic", sessionType: sessionType,
            startedAt: now, endedAt: now, totalQuestions: 0, correctCount: 0, wrongCount: 0,
            averageResponseTimeMs: 0, settingsSnapshot: PracticeSettings()
        ))
    }

    private func attempt(_ id: String, sessionId: String, isCorrect: Bool, daysAgo: Int) -> PracticeAttempt {
        let date = Calendar.current.date(byAdding: .day, value: -daysAgo, to: now)!
        return PracticeAttempt(
            id: id, sessionId: sessionId, userId: "u", moduleId: "kana_basic", itemId: "hiragana_a",
            questionType: .swipeKanaToReading, prompt: "あ", correctAnswer: "a",
            selectedAnswer: isCorrect ? "a" : "ka", selectedDirection: .up, correctDirection: .up,
            isCorrect: isCorrect, responseTimeMs: 1_000, createdAt: date, appVersion: "t", contentVersion: "v"
        )
    }

    func test_givenAttemptsInAndOutOfWeek_whenWeekRange_thenOnlyRecentCounted() {
        let store = Fixture.inMemoryStore()
        seed(store, sessionId: "s1", sessionType: .daily)
        store.recordAttempt(attempt("a1", sessionId: "s1", isCorrect: true, daysAgo: 1), progress: Fixture.progress(itemId: "hiragana_a"))
        store.recordAttempt(attempt("a2", sessionId: "s1", isCorrect: false, daysAgo: 2), progress: Fixture.progress(itemId: "hiragana_a"))
        store.recordAttempt(attempt("a3", sessionId: "s1", isCorrect: true, daysAgo: 20), progress: Fixture.progress(itemId: "hiragana_a"))

        let week = StatsService.rangeSummary(store: store, moduleId: "kana_basic", range: .week, sessionType: nil, now: now)
        XCTAssertEqual(week.totalAttempts, 2, "20 天前的不计入最近 7 天")
        XCTAssertEqual(week.correctRate, 0.5, accuracy: 0.0001)

        let all = StatsService.rangeSummary(store: store, moduleId: "kana_basic", range: .all, sessionType: nil, now: now)
        XCTAssertEqual(all.totalAttempts, 3)
    }

    func test_givenMixedModes_whenFilteredBySpeed_thenOnlySpeedAttempts() {
        let store = Fixture.inMemoryStore()
        seed(store, sessionId: "daily", sessionType: .daily)
        seed(store, sessionId: "speed", sessionType: .speed)
        store.recordAttempt(attempt("a1", sessionId: "daily", isCorrect: true, daysAgo: 0), progress: Fixture.progress(itemId: "hiragana_a"))
        store.recordAttempt(attempt("a2", sessionId: "speed", isCorrect: true, daysAgo: 0), progress: Fixture.progress(itemId: "hiragana_a"))
        store.recordAttempt(attempt("a3", sessionId: "speed", isCorrect: false, daysAgo: 0), progress: Fixture.progress(itemId: "hiragana_a"))

        let speed = StatsService.rangeSummary(store: store, moduleId: "kana_basic", range: .all, sessionType: .speed, now: now)
        XCTAssertEqual(speed.totalAttempts, 2, "只统计极速模式的答题")
    }

    func test_givenAttemptsAcrossDays_whenWeeklyTrend_thenHasSevenPointsWithCounts() {
        let store = Fixture.inMemoryStore()
        seed(store, sessionId: "s1", sessionType: .daily)
        store.recordAttempt(attempt("a1", sessionId: "s1", isCorrect: true, daysAgo: 0), progress: Fixture.progress(itemId: "hiragana_a"))
        store.recordAttempt(attempt("a2", sessionId: "s1", isCorrect: true, daysAgo: 0), progress: Fixture.progress(itemId: "hiragana_a"))
        store.recordAttempt(attempt("a3", sessionId: "s1", isCorrect: false, daysAgo: 3), progress: Fixture.progress(itemId: "hiragana_a"))

        let trend = StatsService.weeklyTrend(store: store, moduleId: "kana_basic", now: now)
        XCTAssertEqual(trend.count, 7)
        XCTAssertEqual(trend.last?.total, 2, "最后一格是今天")
        XCTAssertEqual(trend.last?.correct, 2)
        XCTAssertEqual(trend[3].total, 1, "3 天前一题")
    }

    func test_givenConfusionMaps_whenTopConfusions_thenSortedByCountDesc() {
        let store = Fixture.inMemoryStore()
        store.recordAttempt(
            Fixture.attempt(itemId: "hiragana_shi", isCorrect: false, createdAt: now),
            progress: Fixture.progress(itemId: "hiragana_shi", wrongCount: 3, confusionMap: ["chi": 4, "tsu": 1])
        )
        store.recordAttempt(
            Fixture.attempt(itemId: "hiragana_nu", isCorrect: false, createdAt: now),
            progress: Fixture.progress(itemId: "hiragana_nu", wrongCount: 2, confusionMap: ["me": 2])
        )

        let top = StatsService.topConfusions(store: store, moduleId: "kana_basic", limit: 5)
        XCTAssertEqual(top.first?.confusedWith, "chi", "混淆次数最高的排最前")
        XCTAssertEqual(top.first?.count, 4)
        XCTAssertEqual(top.count, 3)
    }

    // MARK: R13 边界与超时口径

    func test_givenAttemptExactlyAtWeekCutoff_whenWeekRange_thenIncludedButOneSecondEarlierExcluded() {
        let store = Fixture.inMemoryStore()
        seed(store, sessionId: "s1", sessionType: .daily)
        let calendar = Calendar.current
        // 最近 7 天 = 今天 + 之前 6 个完整日历日，cutoff 是 6 天前的 00:00:00。
        let cutoff = calendar.date(byAdding: .day, value: -6, to: calendar.startOfDay(for: now))!

        store.recordAttempt(attempt("edge", sessionId: "s1", isCorrect: true, daysAgo: 0), progress: Fixture.progress(itemId: "hiragana_a"))
        var atCutoff = attempt("a-at", sessionId: "s1", isCorrect: true, daysAgo: 0)
        atCutoff = PracticeAttempt(
            id: atCutoff.id, sessionId: atCutoff.sessionId, userId: atCutoff.userId, moduleId: atCutoff.moduleId,
            itemId: atCutoff.itemId, questionType: atCutoff.questionType, prompt: atCutoff.prompt,
            correctAnswer: atCutoff.correctAnswer, selectedAnswer: atCutoff.selectedAnswer,
            selectedDirection: atCutoff.selectedDirection, correctDirection: atCutoff.correctDirection,
            isCorrect: atCutoff.isCorrect, responseTimeMs: atCutoff.responseTimeMs,
            createdAt: cutoff, appVersion: atCutoff.appVersion, contentVersion: atCutoff.contentVersion
        )
        store.recordAttempt(atCutoff, progress: Fixture.progress(itemId: "hiragana_a"))
        var beforeCutoff = atCutoff
        beforeCutoff = PracticeAttempt(
            id: UUID().uuidString, sessionId: beforeCutoff.sessionId, userId: beforeCutoff.userId, moduleId: beforeCutoff.moduleId,
            itemId: beforeCutoff.itemId, questionType: beforeCutoff.questionType, prompt: beforeCutoff.prompt,
            correctAnswer: beforeCutoff.correctAnswer, selectedAnswer: beforeCutoff.selectedAnswer,
            selectedDirection: beforeCutoff.selectedDirection, correctDirection: beforeCutoff.correctDirection,
            isCorrect: beforeCutoff.isCorrect, responseTimeMs: beforeCutoff.responseTimeMs,
            createdAt: cutoff.addingTimeInterval(-1), appVersion: beforeCutoff.appVersion, contentVersion: beforeCutoff.contentVersion
        )
        store.recordAttempt(beforeCutoff, progress: Fixture.progress(itemId: "hiragana_a"))

        let summary = StatsService.rangeSummary(store: store, moduleId: "kana_basic", range: .week, sessionType: nil, now: now)
        XCTAssertEqual(summary.totalAttempts, 2, "cutoff 整点计入、前一秒排除")
    }

    func test_givenTimeoutAndNormalAttempts_whenRangeSummary_thenAverageIncludesTimeoutElapsed() {
        let store = Fixture.inMemoryStore()
        seed(store, sessionId: "speed", sessionType: .speed)
        // 超时题按限时时长计入平均反应（真实耗时），不产生除零或异常值。
        store.recordAttempt(
            Fixture.attempt(itemId: "hiragana_a", isCorrect: false, responseTimeMs: 3_000, createdAt: now),
            progress: Fixture.progress(itemId: "hiragana_a")
        )
        store.recordAttempt(
            Fixture.attempt(itemId: "hiragana_i", isCorrect: true, responseTimeMs: 1_000, createdAt: now),
            progress: Fixture.progress(itemId: "hiragana_i")
        )

        let summary = StatsService.rangeSummary(store: store, moduleId: "kana_basic", range: .all, sessionType: nil, now: now)
        XCTAssertEqual(summary.averageResponseTimeMs, 2_000)
        XCTAssertEqual(summary.correctRate, 0.5, accuracy: 0.0001)
    }

    func test_givenOtherModuleAttempts_whenQueried_thenIgnored() {
        let store = Fixture.inMemoryStore()
        seed(store, sessionId: "s1", sessionType: .daily)
        var other = attempt("a1", sessionId: "s1", isCorrect: true, daysAgo: 0)
        other = PracticeAttempt(
            id: other.id, sessionId: other.sessionId, userId: other.userId, moduleId: "vocab_n5",
            itemId: other.itemId, questionType: other.questionType, prompt: other.prompt,
            correctAnswer: other.correctAnswer, selectedAnswer: other.selectedAnswer,
            selectedDirection: other.selectedDirection, correctDirection: other.correctDirection,
            isCorrect: other.isCorrect, responseTimeMs: other.responseTimeMs, createdAt: other.createdAt,
            appVersion: other.appVersion, contentVersion: other.contentVersion
        )
        store.recordAttempt(other, progress: Fixture.progress(itemId: "hiragana_a", moduleId: "vocab_n5"))

        let summary = StatsService.rangeSummary(store: store, moduleId: "kana_basic", range: .all, sessionType: nil, now: now)
        XCTAssertEqual(summary.totalAttempts, 0, "其他模块的记录不计入 kana_basic 统计")
    }
}

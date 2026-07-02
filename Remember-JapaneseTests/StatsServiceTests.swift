import XCTest
@testable import Remember_Japanese

/// 覆盖 PDM §14.1 统计口径：已掌握/错题互斥、分母不跨假名类型泄漏、连续天数、正确率。
final class StatsServiceTests: XCTestCase {
    private let module = KanaBasicModule()
    private var hiragana: [LearningItem] { module.selectableItems(scope: .hiragana, groups: [.seion]) }

    private func snapshot(_ store: LocalLearningStore, items: [LearningItem]? = nil) -> StatsSnapshot {
        StatsService.snapshot(store: store, items: items ?? hiragana, moduleId: "kana_basic")
    }

    func test_givenMasteredItemThatWasEverWrong_whenSnapshot_thenNotDoubleCountedAsMistake() {
        let store = Fixture.inMemoryStore()
        store.recordAttempt(
            Fixture.attempt(itemId: "hiragana_a", isCorrect: true, createdAt: Date()),
            progress: Fixture.progress(itemId: "hiragana_a", seenCount: 10, correctCount: 8, wrongCount: 3, masteryLevel: 5)
        )
        store.recordAttempt(
            Fixture.attempt(itemId: "hiragana_i", isCorrect: false, createdAt: Date()),
            progress: Fixture.progress(itemId: "hiragana_i", seenCount: 5, correctCount: 2, wrongCount: 3, masteryLevel: 1)
        )

        let snap = snapshot(store)
        XCTAssertEqual(snap.masteredCount, 1, "只有 level5 的 hiragana_a 算已掌握")
        XCTAssertEqual(snap.mistakeCount, 1, "已掌握的假名即使历史答错也不计入错题")
    }

    func test_givenProgressAcrossKanaTypes_whenSnapshotScopedToHiragana_thenNoDenominatorLeak() {
        let store = Fixture.inMemoryStore()
        store.recordAttempt(
            Fixture.attempt(itemId: "hiragana_a", isCorrect: true, createdAt: Date()),
            progress: Fixture.progress(itemId: "hiragana_a", seenCount: 6, correctCount: 6, masteryLevel: 5)
        )
        store.recordAttempt(
            Fixture.attempt(itemId: "katakana_a", isCorrect: true, createdAt: Date()),
            progress: Fixture.progress(itemId: "katakana_a", seenCount: 6, correctCount: 6, masteryLevel: 5)
        )

        let snap = snapshot(store)
        XCTAssertEqual(snap.totalItems, 46)
        XCTAssertEqual(snap.masteredCount, 1, "片假名的掌握不应泄漏进平假名分子（修复 92/46）")
        XCTAssertLessThanOrEqual(snap.masteredCount, snap.totalItems)
    }

    func test_givenAttemptsOnConsecutiveDays_whenSnapshot_thenStreakIsTwo() {
        let store = Fixture.inMemoryStore()
        let cal = Calendar.current
        let today = cal.startOfDay(for: Date())
        let yesterday = cal.date(byAdding: .day, value: -1, to: today)!
        store.recordAttempt(Fixture.attempt(itemId: "hiragana_a", isCorrect: true, createdAt: today.addingTimeInterval(3_600)),
                            progress: Fixture.progress(itemId: "hiragana_a"))
        store.recordAttempt(Fixture.attempt(itemId: "hiragana_i", isCorrect: true, createdAt: yesterday.addingTimeInterval(3_600)),
                            progress: Fixture.progress(itemId: "hiragana_i"))

        XCTAssertEqual(snapshot(store).streakDays, 2)
    }

    func test_givenGapInAttemptDays_whenSnapshot_thenStreakResetsToOne() {
        let store = Fixture.inMemoryStore()
        let cal = Calendar.current
        let today = cal.startOfDay(for: Date())
        let threeDaysAgo = cal.date(byAdding: .day, value: -3, to: today)!
        store.recordAttempt(Fixture.attempt(itemId: "hiragana_a", isCorrect: true, createdAt: today.addingTimeInterval(3_600)),
                            progress: Fixture.progress(itemId: "hiragana_a"))
        store.recordAttempt(Fixture.attempt(itemId: "hiragana_i", isCorrect: true, createdAt: threeDaysAgo.addingTimeInterval(3_600)),
                            progress: Fixture.progress(itemId: "hiragana_i"))

        XCTAssertEqual(snapshot(store).streakDays, 1)
    }

    func test_givenTodayAttempts_whenSnapshot_thenTodayCorrectRateComputed() {
        let store = Fixture.inMemoryStore()
        store.recordAttempt(Fixture.attempt(itemId: "hiragana_a", isCorrect: true, createdAt: Date()),
                            progress: Fixture.progress(itemId: "hiragana_a"))
        store.recordAttempt(Fixture.attempt(itemId: "hiragana_i", isCorrect: false, createdAt: Date()),
                            progress: Fixture.progress(itemId: "hiragana_i"))

        XCTAssertEqual(snapshot(store).todayCorrectRate, 0.5, accuracy: 0.0001)
        XCTAssertEqual(snapshot(store).todayCompleted, 2)
    }

    // MARK: R13 边界与空态

    func test_givenFreshStore_whenSnapshot_thenAllZerosWithoutCrash() {
        let snap = snapshot(Fixture.inMemoryStore())

        XCTAssertEqual(snap.todayCompleted, 0)
        XCTAssertEqual(snap.todayCorrectRate, 0)
        XCTAssertEqual(snap.yesterdayCorrectRate, 0)
        XCTAssertEqual(snap.streakDays, 0)
        XCTAssertEqual(snap.masteredCount, 0)
        XCTAssertEqual(snap.mistakeCount, 0)
        XCTAssertEqual(snap.dueReviewCount, 0)
        XCTAssertEqual(snap.averageResponseTimeMs, 0)
        XCTAssertTrue(snap.topMistakeItemIds.isEmpty)
        XCTAssertEqual(snap.totalItems, 46, "分母仍是当前范围条目数")
    }

    func test_givenAttemptsStraddlingMidnight_whenSnapshotWithFixedNow_thenSplitByCalendarDay() {
        let store = Fixture.inMemoryStore()
        let now = Fixture.date("2026-06-30T10:00:00Z")
        let todayStart = Calendar.current.startOfDay(for: now)

        // 恰好 00:00:00 属于今天；前一秒属于昨天。
        store.recordAttempt(Fixture.attempt(itemId: "hiragana_a", isCorrect: true, createdAt: todayStart),
                            progress: Fixture.progress(itemId: "hiragana_a"))
        store.recordAttempt(Fixture.attempt(itemId: "hiragana_i", isCorrect: false, createdAt: todayStart.addingTimeInterval(-1)),
                            progress: Fixture.progress(itemId: "hiragana_i"))

        let snap = StatsService.snapshot(store: store, items: hiragana, moduleId: "kana_basic", now: now)

        XCTAssertEqual(snap.todayCompleted, 1, "午夜整点计入今天")
        XCTAssertEqual(snap.todayCorrectRate, 1.0, accuracy: 0.0001)
        XCTAssertEqual(snap.yesterdayCorrectRate, 0.0, accuracy: 0.0001, "昨天只有那道错题")
        XCTAssertEqual(snap.streakDays, 2, "昨天+今天连续两天")
    }

    func test_givenMultipleMistakes_whenSnapshot_thenTopMistakesOrderedByWrongCount() {
        let store = Fixture.inMemoryStore()
        store.recordAttempt(Fixture.attempt(itemId: "hiragana_a", isCorrect: false, createdAt: Date()),
                            progress: Fixture.progress(itemId: "hiragana_a", seenCount: 5, wrongCount: 5, masteryLevel: 1))
        store.recordAttempt(Fixture.attempt(itemId: "hiragana_i", isCorrect: false, createdAt: Date()),
                            progress: Fixture.progress(itemId: "hiragana_i", seenCount: 3, wrongCount: 2, masteryLevel: 1))
        store.recordAttempt(Fixture.attempt(itemId: "hiragana_u", isCorrect: false, createdAt: Date()),
                            progress: Fixture.progress(itemId: "hiragana_u", seenCount: 9, wrongCount: 8, masteryLevel: 1))

        XCTAssertEqual(snapshot(store).topMistakeItemIds, ["hiragana_u", "hiragana_a", "hiragana_i"])
    }
}

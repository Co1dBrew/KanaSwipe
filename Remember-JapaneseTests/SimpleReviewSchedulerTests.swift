import XCTest
@testable import Remember_Japanese

/// 覆盖 PDM §7.3 等级制复习算法：升级/降级、间隔、混淆记录、平均反应时间。
final class SimpleReviewSchedulerTests: XCTestCase {
    private let scheduler = SimpleReviewScheduler()
    private let now = Fixture.date("2026-06-30T12:00:00Z")

    private func review(_ progress: UserItemProgress, _ result: EvaluationResult) -> UserItemProgress {
        scheduler.nextReview(
            progress: progress,
            result: result,
            context: ReviewContext(now: now, userId: "u", moduleId: "kana_basic")
        ).progress
    }

    func test_givenFreshItem_whenFastCorrect_thenLevelsUpAndGetsFastBonusAndTenMinuteInterval() {
        let p = review(
            Fixture.progress(itemId: "hiragana_a"),
            Fixture.result(isCorrect: true, selectedAnswer: "a", responseTimeMs: 1_000)
        )

        XCTAssertEqual(p.masteryLevel, 1)
        XCTAssertEqual(p.masteryScore, 18, accuracy: 0.0001)
        XCTAssertEqual(p.seenCount, 1)
        XCTAssertEqual(p.currentStreak, 1)
        XCTAssertEqual(p.averageResponseTimeMs, 1_000)
        XCTAssertEqual(p.intervalMinutes, 10)
        XCTAssertEqual(p.nextReviewAt, Calendar.current.date(byAdding: .minute, value: 10, to: now))
    }

    func test_givenFreshItem_whenSlowCorrect_thenDoesNotLevelUpAndGetsReducedBonus() {
        let p = review(
            Fixture.progress(itemId: "hiragana_a"),
            Fixture.result(isCorrect: true, selectedAnswer: "a", responseTimeMs: 4_000)
        )

        XCTAssertEqual(p.masteryLevel, 0, "慢速首次答对不应升级")
        XCTAssertEqual(p.masteryScore, 12 * 0.55, accuracy: 0.0001)
        XCTAssertEqual(p.intervalMinutes, 0)
    }

    func test_givenStreakOfOne_whenSecondSlowCorrect_thenStreakForcesLevelUp() {
        let seed = Fixture.progress(itemId: "hiragana_a", seenCount: 1, correctCount: 1, currentStreak: 1, masteryLevel: 1, averageResponseTimeMs: 1_000)
        let p = review(seed, Fixture.result(isCorrect: true, selectedAnswer: "a", responseTimeMs: 4_000))

        XCTAssertEqual(p.currentStreak, 2)
        XCTAssertEqual(p.masteryLevel, 2, "连续 2 次答对即便慢速也应升级")
        XCTAssertEqual(p.intervalMinutes, 24 * 60)
        XCTAssertEqual(p.averageResponseTimeMs, 2_500, "加权平均：(1000*1 + 4000)/2")
    }

    func test_givenFreshItem_whenWrongWithDifferentAnswer_thenRecordsConfusionAndDropsScore() {
        let p = review(
            Fixture.progress(itemId: "hiragana_a"),
            Fixture.result(isCorrect: false, correctAnswer: "a", selectedAnswer: "ka", responseTimeMs: 2_000)
        )

        XCTAssertEqual(p.wrongCount, 1)
        XCTAssertEqual(p.wrongStreak, 1)
        XCTAssertEqual(p.currentStreak, 0)
        XCTAssertEqual(p.masteryScore, 0, accuracy: 0.0001)
        XCTAssertEqual(p.confusionMap["ka"], 1)
        XCTAssertEqual(p.lastWrongAt, now)
        XCTAssertEqual(p.intervalMinutes, 0)
    }

    func test_givenMasteredItem_whenSingleWrong_thenDropsToLevelTwo() {
        let seed = Fixture.progress(itemId: "hiragana_a", masteryLevel: 5)
        let p = review(seed, Fixture.result(isCorrect: false, selectedAnswer: "ka", responseTimeMs: 2_000))

        XCTAssertEqual(p.masteryLevel, 2, "已掌握后单次答错下调到 2")
    }

    func test_givenLevelThree_whenTwoConsecutiveWrong_thenLevelCappedAtOne() {
        let seed = Fixture.progress(itemId: "hiragana_a", wrongStreak: 1, masteryLevel: 3)
        let p = review(seed, Fixture.result(isCorrect: false, selectedAnswer: "ka", responseTimeMs: 2_000))

        XCTAssertEqual(p.wrongStreak, 2)
        XCTAssertEqual(p.masteryLevel, 1, "连续答错等级压到 1")
    }

    func test_givenMaxLevel_whenFastCorrect_thenLevelStaysAtFiveAndIsMastered() {
        let seed = Fixture.progress(itemId: "hiragana_a", masteryLevel: 5)
        let p = review(seed, Fixture.result(isCorrect: true, selectedAnswer: "a", responseTimeMs: 1_000))

        XCTAssertEqual(p.masteryLevel, 5, "等级不能超过 5")
        XCTAssertTrue(p.isMastered)
        XCTAssertEqual(p.intervalMinutes, 21 * 24 * 60)
    }

    func test_givenTimeoutWithEmptySelectedAnswer_whenWrong_thenConfusionMapNotPolluted() {
        // 极速模式超时：selectedAnswer 为空串，不能写进混淆表（否则干扰项/统计会出现空读音）。
        let p = review(
            Fixture.progress(itemId: "hiragana_a"),
            Fixture.result(isCorrect: false, correctAnswer: "a", selectedAnswer: "", responseTimeMs: 3_000)
        )

        XCTAssertEqual(p.wrongCount, 1, "超时仍计为答错")
        XCTAssertTrue(p.confusionMap.isEmpty, "空选择不得写入混淆表")
    }

    func test_givenSameCorrectAnswer_whenCorrect_thenConfusionMapUnchanged() {
        let p = review(
            Fixture.progress(itemId: "hiragana_a"),
            Fixture.result(isCorrect: false, correctAnswer: "a", selectedAnswer: "a", responseTimeMs: 2_000)
        )
        XCTAssertTrue(p.confusionMap.isEmpty, "选中答案与正确答案相同不写入混淆表")
    }
}

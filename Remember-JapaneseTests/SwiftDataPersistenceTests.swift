import XCTest
@testable import Remember_Japanese

/// P10-Step2（R18）：SwiftData 后端契约。
/// 全部使用内存容器（同一 persistence 实例内读写；新建实例=新容器，因此跨实例重开测试不适用于内存模式）。
final class SwiftDataPersistenceTests: XCTestCase {
    private func makePersistence() throws -> SwiftDataPersistence {
        try SwiftDataPersistence(inMemoryOnly: true)
    }

    private var richAttempt: PracticeAttempt {
        PracticeAttempt(
            id: "a1", sessionId: "s1", userId: "u1", moduleId: "kana_basic", itemId: "hiragana_shi",
            questionType: .swipeKanaToReading, prompt: "し", correctAnswer: "shi", selectedAnswer: "chi",
            selectedDirection: .left, correctDirection: .up, isCorrect: false, responseTimeMs: 2_345,
            createdAt: Fixture.date("2026-06-29T09:30:00Z"), appVersion: "1.0", contentVersion: "kana_basic_1.0.0"
        )
    }

    func test_givenEmptyBackend_whenLoad_thenNil() throws {
        XCTAssertNil(try makePersistence().load(), "无用户行时视为空后端（触发首启初始化/迁移）")
    }

    func test_givenRichSnapshot_whenReplaceAllAndLoad_thenFullFieldFidelity() throws {
        let persistence = try makePersistence()
        var settings = PracticeSettings()
        settings.scope = .katakana
        var snapshot = LearningSnapshot.fresh()
        snapshot.userId = "u1"
        snapshot.attempts = [richAttempt]
        snapshot.progressByItemId = ["hiragana_shi": Fixture.progress(
            itemId: "hiragana_shi", seenCount: 7, correctCount: 4, wrongCount: 3,
            masteryLevel: 2, masteryScore: 41.5, averageResponseTimeMs: 1_800,
            lastWrongAt: Fixture.date("2026-06-29T09:30:00Z"),
            nextReviewAt: Fixture.date("2026-06-30T09:30:00Z"),
            confusionMap: ["chi": 2, "tsu": 1]
        )]
        snapshot.sessions = [PracticeSession(
            id: "s1", userId: "u1", moduleId: "kana_basic", sessionType: .speed,
            startedAt: Fixture.date("2026-06-29T09:00:00Z"), endedAt: Fixture.date("2026-06-29T09:10:00Z"),
            totalQuestions: 20, correctCount: 15, wrongCount: 5, averageResponseTimeMs: 1_500,
            settingsSnapshot: settings
        )]

        persistence.replaceAll(snapshot)
        let loaded = try XCTUnwrap(persistence.load())

        XCTAssertEqual(loaded.userId, "u1")
        XCTAssertEqual(loaded.attempts, [richAttempt], "答题记录逐字段一致（含方向枚举/日期）")

        let progress = try XCTUnwrap(loaded.progressByItemId["hiragana_shi"])
        XCTAssertEqual(progress.confusionMap, ["chi": 2, "tsu": 1], "混淆表经 JSON 列往返无损")
        XCTAssertEqual(progress.masteryScore, 41.5, accuracy: 0.0001)
        XCTAssertEqual(progress.nextReviewAt, Fixture.date("2026-06-30T09:30:00Z"))

        let session = try XCTUnwrap(loaded.sessions.first)
        XCTAssertEqual(session.sessionType, .speed)
        XCTAssertEqual(session.settingsSnapshot.scope, .katakana, "设置快照往返无损")
    }

    func test_givenIncrementalWrites_whenLoad_thenAllPresentAndUpsertOverwrites() throws {
        let persistence = try makePersistence()
        persistence.replaceAll(.fresh())

        persistence.appendAttempt(richAttempt)
        persistence.upsertProgress(Fixture.progress(itemId: "hiragana_shi", seenCount: 1, masteryLevel: 1))
        persistence.upsertProgress(Fixture.progress(itemId: "hiragana_shi", seenCount: 2, masteryLevel: 2))
        persistence.appendSession(PracticeSession(
            id: "s1", userId: "u", moduleId: "kana_basic", sessionType: .daily,
            startedAt: Fixture.date("2026-06-30T10:00:00Z"), endedAt: nil,
            totalQuestions: 1, correctCount: 1, wrongCount: 0, averageResponseTimeMs: 900,
            settingsSnapshot: PracticeSettings()
        ))

        let loaded = try XCTUnwrap(persistence.load())
        XCTAssertEqual(loaded.attempts.count, 1)
        XCTAssertEqual(loaded.progressByItemId.count, 1, "upsert 不得产生重复行")
        XCTAssertEqual(loaded.progressByItemId["hiragana_shi"]?.masteryLevel, 2, "upsert 覆盖旧值")
        XCTAssertEqual(loaded.sessions.count, 1)
    }

    func test_givenAttemptsOutOfOrder_whenLoad_thenSortedByCreatedAt() throws {
        let persistence = try makePersistence()
        persistence.replaceAll(.fresh())

        persistence.appendAttempt(Fixture.attempt(itemId: "hiragana_i", isCorrect: true, createdAt: Fixture.date("2026-06-30T12:00:00Z")))
        persistence.appendAttempt(Fixture.attempt(itemId: "hiragana_a", isCorrect: true, createdAt: Fixture.date("2026-06-30T10:00:00Z")))

        let loaded = try XCTUnwrap(persistence.load())
        XCTAssertEqual(loaded.attempts.map(\.itemId), ["hiragana_a", "hiragana_i"], "按时间升序，与追加序语义一致")
    }

    // MARK: UserDefaults → SwiftData 端到端迁移

    func test_givenUserDefaultsData_whenMigratedToSwiftData_thenSnapshotEqualAndIdempotent() throws {
        let suite = "kanaswipe.tests.\(UUID().uuidString)"
        let defaults = UserDefaults(suiteName: suite)!
        defaults.removePersistentDomain(forName: suite)
        let source = UserDefaultsPersistence(userDefaults: defaults)
        var snapshot = LearningSnapshot.fresh()
        snapshot.userId = "ud-user"
        snapshot.attempts = [richAttempt]
        snapshot.progressByItemId = ["hiragana_shi": Fixture.progress(itemId: "hiragana_shi", wrongCount: 3, confusionMap: ["chi": 2])]
        source.replaceAll(snapshot)

        let target = try makePersistence()
        XCTAssertTrue(LearningDataMigrator.migrateIfNeeded(from: source, to: target))

        let migrated = try XCTUnwrap(target.load())
        XCTAssertEqual(migrated.userId, "ud-user", "匿名 userId 迁移后不变（保护学习进度归属）")
        XCTAssertEqual(migrated.attempts, [richAttempt])
        XCTAssertEqual(migrated.progressByItemId["hiragana_shi"]?.confusionMap, ["chi": 2])
        XCTAssertNotNil(source.load(), "UserDefaults 源数据保留作备份")

        XCTAssertFalse(LearningDataMigrator.migrateIfNeeded(from: source, to: target), "迁移幂等")
        XCTAssertEqual(target.load()?.attempts.count, 1, "重复迁移不产生重复数据")
    }

    // MARK: store 集成（SwiftData 后端）

    func test_givenStoreOverSwiftData_whenRecordAttempt_thenReloadedStoreSeesData() throws {
        let persistence = try makePersistence()
        let settingsSuite = "kanaswipe.tests.\(UUID().uuidString)"
        let settingsDefaults = UserDefaults(suiteName: settingsSuite)!
        settingsDefaults.removePersistentDomain(forName: settingsSuite)
        let settingsBackend = UserDefaultsPersistence(userDefaults: settingsDefaults)

        let store = LocalLearningStore(settingsPersistence: settingsBackend, dataPersistence: persistence)
        let firstUserId = store.userId
        store.recordAttempt(
            Fixture.attempt(itemId: "hiragana_a", isCorrect: true, createdAt: Fixture.date("2026-06-30T10:00:00Z")),
            progress: Fixture.progress(itemId: "hiragana_a", seenCount: 1, masteryLevel: 1)
        )

        // 同一容器上重建 store，模拟重启后的加载路径。
        let reopened = LocalLearningStore(settingsPersistence: settingsBackend, dataPersistence: persistence)
        XCTAssertEqual(reopened.userId, firstUserId, "userId 跨启动稳定")
        XCTAssertEqual(reopened.attempts.count, 1)
        XCTAssertEqual(reopened.progressByItemId["hiragana_a"]?.masteryLevel, 1)
        XCTAssertTrue(reopened.hasLearningData)
    }
}

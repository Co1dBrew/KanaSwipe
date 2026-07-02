import XCTest
@testable import Remember_Japanese

/// P10-Step1（R17）：Repository 抽象后的持久化行为契约。
/// 覆盖旧单键迁移（此前无测试！）、增量写回读、迁移器幂等与不覆盖语义。
final class PersistenceTests: XCTestCase {
    private func freshDefaults() -> UserDefaults {
        let suite = "kanaswipe.tests.\(UUID().uuidString)"
        let defaults = UserDefaults(suiteName: suite)!
        defaults.removePersistentDomain(forName: suite)
        return defaults
    }

    // MARK: 旧版单键存储迁移

    private let legacyKey = "kanaSwipe.localLearningStore.v1"

    private func seedLegacyBlob(into defaults: UserDefaults, userId: String) {
        // 手工构造旧格式 JSON（结构见 UserDefaultsPersistence.PersistedState）。
        let legacyJSON = """
        {"userId":"\(userId)",
         "settings":{"scope":"katakana","dailyQuestionTarget":90},
         "progressByItemId":{},
         "attempts":[],
         "sessions":[]}
        """
        defaults.set(Data(legacyJSON.utf8), forKey: legacyKey)
    }

    func test_givenLegacySingleKeyBlob_whenStoreOpens_thenDataAndSettingsMigratedAndLegacyRemoved() {
        let defaults = freshDefaults()
        seedLegacyBlob(into: defaults, userId: "legacy-user")

        let store = LocalLearningStore(userDefaults: defaults)

        XCTAssertEqual(store.userId, "legacy-user", "旧数据的匿名 userId 必须保留")
        XCTAssertEqual(store.settings.scope, .katakana, "旧设置随迁")
        XCTAssertEqual(store.settings.dailyQuestionTarget, 90)
        XCTAssertEqual(store.settings.dailyNewCount, 5, "旧格式缺失的新字段容错回退默认")
        XCTAssertNil(defaults.data(forKey: legacyKey), "迁移后清理旧键")

        // 重开验证迁移已落到新键。
        let reopened = LocalLearningStore(userDefaults: defaults)
        XCTAssertEqual(reopened.userId, "legacy-user")
        XCTAssertEqual(reopened.settings.scope, .katakana)
    }

    func test_givenLegacyBlob_whenDataLoadedBeforeSettings_thenSettingsStillMigrated() {
        // 调用顺序无关性：先 load() 清理旧键，loadSettings() 仍能拿到已补写的设置。
        let defaults = freshDefaults()
        seedLegacyBlob(into: defaults, userId: "legacy-user")
        let persistence = UserDefaultsPersistence(userDefaults: defaults)

        _ = persistence.load()
        let settings = persistence.loadSettings()

        XCTAssertEqual(settings?.scope, .katakana, "数据先行迁移时设置一并补写到新键")
    }

    // MARK: 增量写回读

    func test_givenIncrementalWrites_whenReopened_thenAllRecordsPresent() {
        let defaults = freshDefaults()
        let persistence = UserDefaultsPersistence(userDefaults: defaults)
        persistence.replaceAll(.fresh())

        persistence.appendAttempt(Fixture.attempt(itemId: "hiragana_a", isCorrect: true, createdAt: Fixture.date("2026-06-30T10:00:00Z")))
        persistence.upsertProgress(Fixture.progress(itemId: "hiragana_a", seenCount: 1, masteryLevel: 1))
        persistence.upsertProgress(Fixture.progress(itemId: "hiragana_a", seenCount: 2, masteryLevel: 2))
        persistence.appendSession(PracticeSession(
            id: "s1", userId: "u", moduleId: "kana_basic", sessionType: .daily,
            startedAt: Fixture.date("2026-06-30T10:00:00Z"), endedAt: nil,
            totalQuestions: 1, correctCount: 1, wrongCount: 0,
            averageResponseTimeMs: 900, settingsSnapshot: PracticeSettings()
        ))

        let reopened = UserDefaultsPersistence(userDefaults: defaults).load()

        XCTAssertEqual(reopened?.attempts.count, 1)
        XCTAssertEqual(reopened?.progressByItemId["hiragana_a"]?.masteryLevel, 2, "upsert 应覆盖不追加")
        XCTAssertEqual(reopened?.progressByItemId.count, 1)
        XCTAssertEqual(reopened?.sessions.first?.id, "s1")
    }

    // MARK: 迁移器

    func test_givenSourceWithDataAndEmptyTarget_whenMigrate_thenCopiedAndSourceKept() {
        let source = UserDefaultsPersistence(userDefaults: freshDefaults())
        var snapshot = LearningSnapshot.fresh()
        snapshot.attempts = [Fixture.attempt(itemId: "hiragana_a", isCorrect: true, createdAt: Fixture.date("2026-06-30T10:00:00Z"))]
        source.replaceAll(snapshot)
        let target = UserDefaultsPersistence(userDefaults: freshDefaults())

        XCTAssertTrue(LearningDataMigrator.migrateIfNeeded(from: source, to: target))

        XCTAssertEqual(target.load()?.userId, snapshot.userId)
        XCTAssertEqual(target.load()?.attempts.count, 1)
        XCTAssertNotNil(source.load(), "源数据保留作回滚备份")
    }

    func test_givenTargetAlreadyHasData_whenMigrate_thenNoOverwrite() {
        let source = UserDefaultsPersistence(userDefaults: freshDefaults())
        source.replaceAll(.fresh())
        let target = UserDefaultsPersistence(userDefaults: freshDefaults())
        var targetSnapshot = LearningSnapshot.fresh()
        targetSnapshot.userId = "target-user"
        target.replaceAll(targetSnapshot)

        XCTAssertFalse(LearningDataMigrator.migrateIfNeeded(from: source, to: target))
        XCTAssertEqual(target.load()?.userId, "target-user", "已有数据（含重置后的空快照）不得被覆盖")
    }

    func test_givenEmptySource_whenMigrate_thenNothingHappens() {
        let source = UserDefaultsPersistence(userDefaults: freshDefaults())
        let target = UserDefaultsPersistence(userDefaults: freshDefaults())

        XCTAssertFalse(LearningDataMigrator.migrateIfNeeded(from: source, to: target))
        XCTAssertNil(target.load())
    }
}

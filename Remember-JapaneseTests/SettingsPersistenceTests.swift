import XCTest
@testable import Remember_Japanese

/// 覆盖 PDM §6 设置：预设应用、持久化（验收 C6）、容错解码、数据重置保留设置。
final class SettingsPersistenceTests: XCTestCase {
    func test_givenIntensivePreset_whenApplied_thenTargetsMatchPreset() {
        var settings = PracticeSettings()
        settings.apply(.intensive)

        XCTAssertEqual(settings.dailyQuestionTarget, 100)
        XCTAssertEqual(settings.dailyNewCount, 8)
        XCTAssertEqual(settings.roundQuestionCount, 20)
    }

    func test_givenLightPreset_whenApplied_thenTargetsMatchPreset() {
        var settings = PracticeSettings()
        settings.apply(.light)

        XCTAssertEqual(settings.dailyQuestionTarget, 30)
        XCTAssertEqual(settings.dailyNewCount, 3)
    }

    func test_givenSettingsChanged_whenStoreReopened_thenSettingsPersist() {
        let suite = "kanaswipe.tests.\(UUID().uuidString)"
        let defaults = UserDefaults(suiteName: suite)!
        defaults.removePersistentDomain(forName: suite)

        let store1 = LocalLearningStore(userDefaults: defaults)
        store1.settings.scope = .katakana
        store1.settings.dailyQuestionTarget = 120
        store1.settings.speechRate = 1.1

        let store2 = LocalLearningStore(userDefaults: defaults)
        XCTAssertEqual(store2.settings.scope, .katakana)
        XCTAssertEqual(store2.settings.dailyQuestionTarget, 120)
        XCTAssertEqual(store2.settings.speechRate, 1.1, accuracy: 0.0001)
    }

    func test_givenPartialSettingsJSON_whenDecoded_thenMissingKeysFallBackToDefaults() throws {
        let json = Data(#"{"scope":"katakana"}"#.utf8)
        let settings = try JSONDecoder.appDecoder.decode(PracticeSettings.self, from: json)

        XCTAssertEqual(settings.scope, .katakana, "已存在的键正常解码")
        XCTAssertEqual(settings.dailyQuestionTarget, 60, "缺失的键回退默认值，不整体重置")
        XCTAssertEqual(settings.speechRate, 0.75, accuracy: 0.0001)
        XCTAssertTrue(settings.speakReadingEnabled)
        XCTAssertEqual(settings.speedTimeLimit, 3, "新增字段缺失时回退默认值")
        XCTAssertEqual(settings.kanaGroups, [.seion], "缺失分组字段回退清音")
    }

    func test_givenDefaultSettings_thenSpeedTimeLimitIsThreeSeconds() {
        XCTAssertEqual(PracticeSettings().speedTimeLimit, 3)
    }

    func test_givenDefaultSettings_thenOnlySeionGroup() {
        XCTAssertEqual(PracticeSettings().kanaGroups, [.seion])
    }

    func test_givenKanaGroupsChanged_whenStoreReopened_thenPersists() {
        let suite = "kanaswipe.tests.\(UUID().uuidString)"
        let defaults = UserDefaults(suiteName: suite)!
        defaults.removePersistentDomain(forName: suite)

        let store1 = LocalLearningStore(userDefaults: defaults)
        store1.settings.kanaGroups = [.seion, .youon]

        let store2 = LocalLearningStore(userDefaults: defaults)
        XCTAssertEqual(store2.settings.kanaGroups, [.seion, .youon])
    }

    func test_givenEmptyKanaGroupsJSON_whenDecoded_thenFallsBackToSeion() throws {
        let json = Data(#"{"kanaGroups":[]}"#.utf8)
        let settings = try JSONDecoder.appDecoder.decode(PracticeSettings.self, from: json)
        XCTAssertEqual(settings.kanaGroups, [.seion], "空分组回退到清音，避免无题可练")
    }

    // MARK: 单字段损坏容错（R12 审计：损坏一个字段不得重置整份设置）

    func test_givenOneCorruptedField_whenDecoded_thenOnlyThatFieldFallsBack() throws {
        // speechRate 类型损坏（字符串），其余字段应完好保留。
        let json = Data(#"{"scope":"katakana","dailyQuestionTarget":120,"speechRate":"fast"}"#.utf8)
        let settings = try JSONDecoder.appDecoder.decode(PracticeSettings.self, from: json)

        XCTAssertEqual(settings.scope, .katakana, "完好字段不受损坏字段牵连")
        XCTAssertEqual(settings.dailyQuestionTarget, 120)
        XCTAssertEqual(settings.speechRate, 0.75, accuracy: 0.0001, "损坏字段回退默认值")
    }

    func test_givenFutureKanaGroupValue_whenDecoded_thenGroupsFallBackToSeionOthersKept() throws {
        // 模拟 App 降级：新版本写入了旧版不认识的分组枚举值。
        let json = Data(#"{"scope":"mixed","kanaGroups":["seion","sokuon_future"]}"#.utf8)
        let settings = try JSONDecoder.appDecoder.decode(PracticeSettings.self, from: json)

        XCTAssertEqual(settings.scope, .mixed, "其他字段不受影响")
        XCTAssertEqual(settings.kanaGroups, [.seion], "无法解析的分组集合回退清音")
    }

    // MARK: 设置对新会话即时生效（R12 审计）

    func test_givenRoundCountChanged_whenNewSessionCreated_thenNewCountTakesEffect() {
        let store = Fixture.inMemoryStore()
        store.settings.scope = .hiragana
        store.settings.speakReadingEnabled = false
        store.settings.hapticsEnabled = false
        store.settings.roundQuestionCount = 10

        let vm = PracticeViewModel(
            module: KanaBasicModule(),
            store: store,
            sessionType: .free,
            advanceScheduler: ManualDelayScheduler()
        )

        XCTAssertEqual(vm.questions.count, 10, "新会话应读取最新设置")
        XCTAssertEqual(vm.progressText, "剩余 10 题")
    }

    func test_givenSpeedTimeLimitChanged_whenStoreReopened_thenPersists() {
        let suite = "kanaswipe.tests.\(UUID().uuidString)"
        let defaults = UserDefaults(suiteName: suite)!
        defaults.removePersistentDomain(forName: suite)

        let store1 = LocalLearningStore(userDefaults: defaults)
        store1.settings.speedTimeLimit = 5

        let store2 = LocalLearningStore(userDefaults: defaults)
        XCTAssertEqual(store2.settings.speedTimeLimit, 5)
    }

    func test_givenFreshStore_whenAttemptRecorded_thenHasLearningDataFlips() {
        let store = Fixture.inMemoryStore()
        XCTAssertFalse(store.hasLearningData, "全新用户没有学习数据")

        store.recordAttempt(
            Fixture.attempt(itemId: "hiragana_a", isCorrect: true, createdAt: Date()),
            progress: Fixture.progress(itemId: "hiragana_a")
        )

        XCTAssertTrue(store.hasLearningData, "有答题记录后应识别为老用户")
    }

    func test_givenLearningData_whenReset_thenDataClearedButSettingsKept() {
        let store = Fixture.inMemoryStore()
        store.settings.scope = .katakana
        store.recordAttempt(
            Fixture.attempt(itemId: "hiragana_a", isCorrect: true, createdAt: Date()),
            progress: Fixture.progress(itemId: "hiragana_a", masteryLevel: 3)
        )
        XCTAssertFalse(store.attempts.isEmpty)

        store.resetLearningData()

        XCTAssertTrue(store.attempts.isEmpty)
        XCTAssertTrue(store.progress(moduleId: "kana_basic").isEmpty)
        XCTAssertEqual(store.settings.scope, .katakana, "重置学习数据应保留设置")
    }
}

import XCTest
@testable import Remember_Japanese

/// 覆盖 PDM §8 干扰项、§4.5 方向均衡、§5.2/§5.3 范围与题池选择。
final class KanaBasicModuleTests: XCTestCase {
    private let module = KanaBasicModule()

    // MARK: 内容与范围

    func test_givenModule_whenLoadItems_thenIncludesAllKanaGroups() {
        // 清音 92 + 浊音 40 + 半浊音 10 + 拗音 66 = 208
        XCTAssertEqual(module.loadItems().count, 208)
    }

    func test_givenSeionOnly_whenSelectable_then46PerKanaType() {
        XCTAssertEqual(module.selectableItems(scope: .hiragana, groups: [.seion]).count, 46)
        XCTAssertEqual(module.selectableItems(scope: .katakana, groups: [.seion]).count, 46)
        XCTAssertEqual(module.selectableItems(scope: .mixed, groups: [.seion]).count, 92)
    }

    func test_givenGroupFilter_whenSelectable_thenCountsMatchGroupSizes() {
        XCTAssertEqual(module.selectableItems(scope: .hiragana, groups: [.dakuon]).count, 20)
        XCTAssertEqual(module.selectableItems(scope: .hiragana, groups: [.handakuon]).count, 5)
        XCTAssertEqual(module.selectableItems(scope: .hiragana, groups: [.youon]).count, 33)
        XCTAssertEqual(
            module.selectableItems(scope: .hiragana, groups: [.seion, .dakuon, .handakuon, .youon]).count,
            104
        )
    }

    func test_givenHiraganaScope_whenSelectable_thenEveryItemTaggedHiragana() {
        let all = Set(KanaGroup.allCases)
        XCTAssertTrue(module.selectableItems(scope: .hiragana, groups: all).allSatisfy { $0.hasTag("hiragana") })
        XCTAssertTrue(module.selectableItems(scope: .katakana, groups: all).allSatisfy { $0.hasTag("katakana") })
    }

    func test_givenKnownItemId_whenLookedUp_thenReturnsItem() {
        XCTAssertEqual(module.item(withId: "hiragana_ka")?.displayText, "か")
        XCTAssertEqual(module.item(withId: "katakana_shi")?.displayText, "シ")
        XCTAssertNil(module.item(withId: "does_not_exist"))
    }

    // MARK: 干扰项（§8.1）

    func test_givenAnyKana_whenMakeQuestion_thenFourUniqueOptionsWithExactlyOneCorrect() {
        for item in module.loadItems() {
            let q = module.makeQuestion(for: item)

            XCTAssertEqual(q.options.count, 4, "\(item.id) 应有 4 个选项")
            let labels = q.options.map(\.label)
            XCTAssertEqual(Set(labels).count, 4, "\(item.id) 选项标签不能重复")
            XCTAssertEqual(q.correctOption?.value, item.primaryAnswer, "\(item.id) 正确选项必须是本假名读音")
            XCTAssertEqual(labels.filter { $0 == item.primaryAnswer }.count, 1, "\(item.id) 正确答案只出现一次")

            let directions = q.options.compactMap(\.direction)
            XCTAssertEqual(Set(directions).count, 4, "\(item.id) 四个方向各一")
        }
    }

    func test_givenDirtyEmptyConfusionKey_whenMakeQuestion_thenNoEmptyOptionLabels() {
        // 防御历史脏数据：早期版本超时会把空串写入混淆表，选项标签不得为空。
        let item = module.item(withId: "hiragana_a")!
        let progress = Fixture.progress(itemId: "hiragana_a", confusionMap: ["": 9, "ka": 1])

        for _ in 0..<10 {
            let q = module.makeQuestion(for: item, allItems: module.selectableItems(scope: .hiragana, groups: [.seion]), progress: progress)
            XCTAssertTrue(q.options.allSatisfy { !$0.label.isEmpty }, "任何选项标签都不能为空")
            XCTAssertTrue(q.options.contains { $0.value == "ka" }, "真实混淆读音仍应优先作干扰项")
        }
    }

    func test_givenConfusionHistory_whenMakeQuestion_thenConfusedReadingUsedAsDistractor() {
        let item = module.item(withId: "hiragana_shi")!
        let progress = Fixture.progress(itemId: "hiragana_shi", confusionMap: ["chi": 5])
        let q = module.makeQuestion(for: item, allItems: module.selectableItems(scope: .hiragana, groups: [.seion]), progress: progress)

        XCTAssertTrue(q.options.contains { $0.value == "chi" }, "历史混淆读音应优先作为干扰项")
    }

    // MARK: 方向均衡（§4.5 / §18.1）

    func test_givenFreeSession_whenGenerateQuestions_thenCorrectDirectionsAreBalanced() {
        let context = PracticeContext(
            userId: "u",
            sessionType: .free,
            settings: PracticeSettings(),
            targetCount: 40,
            now: Date(),
            progressByItemId: [:]
        )
        let questions = module.generateQuestions(context: context)
        XCTAssertEqual(questions.count, 40)

        var counts: [SwipeDirection: Int] = [:]
        for q in questions {
            if let d = q.correctDirection { counts[d, default: 0] += 1 }
        }
        XCTAssertEqual(counts.keys.count, 4, "四个方向都应作为正确方向出现过")
        let spread = (counts.values.max() ?? 0) - (counts.values.min() ?? 0)
        XCTAssertLessThanOrEqual(spread, 1, "正确方向分布的极差不应超过 1")
    }

    // MARK: 题池选择（§5.3）

    func test_givenMistakeSession_whenGenerateQuestions_thenOnlyWrongItemsAppear() {
        var settings = PracticeSettings()
        settings.scope = .hiragana
        let progress = ["hiragana_shi": Fixture.progress(itemId: "hiragana_shi", wrongCount: 3)]
        let context = PracticeContext(
            userId: "u",
            sessionType: .mistake,
            settings: settings,
            targetCount: 10,
            now: Date(),
            progressByItemId: progress
        )
        let questions = module.generateQuestions(context: context)

        XCTAssertFalse(questions.isEmpty)
        XCTAssertTrue(questions.allSatisfy { $0.itemId == "hiragana_shi" }, "错题模式只出现答错过的假名")
    }

    func test_givenDakuonGroupOnly_whenGenerate_thenOnlyDakuonItems() {
        var settings = PracticeSettings()
        settings.scope = .hiragana
        settings.kanaGroups = [.dakuon]
        let context = PracticeContext(
            userId: "u",
            sessionType: .free,
            settings: settings,
            targetCount: 15,
            now: Date(),
            progressByItemId: [:]
        )

        let questions = module.generateQuestions(context: context)

        XCTAssertFalse(questions.isEmpty)
        XCTAssertTrue(
            questions.allSatisfy { module.item(withId: $0.itemId)?.hasTag("dakuon") == true },
            "只选浊音分组时不应出现清音/拗音"
        )
    }

    func test_givenRecycleRequest_whenMakeRecycleQuestion_thenAvoidsPreviousCorrectDirection() {
        let item = module.item(withId: "hiragana_a")!
        // 多次生成，回收题的正确方向应避开传入方向（允许极少数被迫重复）。
        var avoidedCount = 0
        let attempts = 40
        for _ in 0..<attempts {
            let q = module.makeRecycleQuestion(for: item, progress: nil, avoiding: .up, settings: PracticeSettings())
            if q.correctDirection != .up { avoidedCount += 1 }
        }
        XCTAssertGreaterThan(avoidedCount, attempts / 2, "回收题应尽量避开上一题的正确方向")
    }
}

import XCTest
@testable import Remember_Japanese

/// R11 内容完整性审计（PDM §8.4 / §10.9 / §12）：
/// 逐项校验内容包结构、scope×分组筛选纯度、ji/zu 重复标签防线、混淆组有效性、兜底一致性。
final class ContentValidationTests: XCTestCase {
    private let module = KanaBasicModule()
    private var items: [LearningItem] { module.loadItems() }

    private let groupTags: Set<String> = ["seion", "dakuon", "handakuon", "youon"]

    // MARK: 结构校验

    func test_givenAllItems_thenIdsUniqueAndRequiredFieldsValid() {
        XCTAssertEqual(Set(items.map(\.id)).count, items.count, "id 必须全局唯一")

        for item in items {
            XCTAssertEqual(item.moduleId, "kana_basic", "\(item.id) moduleId")
            XCTAssertEqual(item.itemType, .kana, "\(item.id) itemType")
            XCTAssertFalse(item.displayText.isEmpty, "\(item.id) displayText 非空")
            XCTAssertFalse(item.primaryAnswer.isEmpty, "\(item.id) primaryAnswer 非空")
            XCTAssertEqual(item.contentVersion, "kana_basic_1.0.0", "\(item.id) contentVersion 稳定")

            let kanaType = item.metadata["kanaType"]
            XCTAssertTrue(kanaType == "hiragana" || kanaType == "katakana", "\(item.id) kanaType 合法")
            XCTAssertTrue(item.hasTag(kanaType ?? ""), "\(item.id) 类型 tag 与 metadata 一致")
            XCTAssertTrue(item.id.hasPrefix("\(kanaType ?? "")_"), "\(item.id) id 前缀与类型一致")

            let groupsOnItem = item.tags.filter(groupTags.contains)
            XCTAssertEqual(groupsOnItem.count, 1, "\(item.id) 必须且只能属于一个字符集分组")

            let pairKey = kanaType == "hiragana" ? "katakanaPair" : "hiraganaPair"
            XCTAssertFalse(item.metadata[pairKey]?.isEmpty ?? true, "\(item.id) 缺少平/片对照 metadata")
        }
    }

    func test_givenYouonItems_thenDisplayTextIsTwoCharacters() {
        let youon = items.filter { $0.hasTag("youon") }
        XCTAssertEqual(youon.count, 66)
        XCTAssertTrue(youon.allSatisfy { $0.displayText.count == 2 }, "拗音由两个假名组成")
    }

    // MARK: scope × 分组筛选纯度

    func test_givenEveryScopeGroupCombo_whenSelectable_thenNoItemOutsideSelection() {
        let scopes: [KanaPracticeScope] = [.hiragana, .katakana, .mixed]
        let allGroupSets: [Set<KanaGroup>] = [[.seion], [.dakuon], [.handakuon], [.youon], [.seion, .youon], Set(KanaGroup.allCases)]

        for scope in scopes {
            for groups in allGroupSets {
                let tags = Set(groups.map(\.tag))
                let selected = module.selectableItems(scope: scope, groups: groups)

                for item in selected {
                    if scope != .mixed {
                        XCTAssertTrue(item.hasTag(scope == .hiragana ? "hiragana" : "katakana"), "\(item.id) 超出 \(scope) 范围")
                    }
                    XCTAssertTrue(item.tags.contains(where: tags.contains), "\(item.id) 超出分组 \(groups)")
                }
            }
        }
    }

    // MARK: ji/zu 重复标签防线（PDM §8.4：同一题选项禁止重复标签）

    func test_givenJiZuPairs_whenQuestionsGenerated_thenNeverTwoOptionsWithSameLabel() {
        let dakuonPool = module.selectableItems(scope: .hiragana, groups: [.seion, .dakuon])
        // じ(ji)/ぢ(di→ji)、ず(zu)/づ(du→zu) 是唯一的重复读音来源，逐个反复生成验证。
        for itemId in ["hiragana_ji", "hiragana_di", "hiragana_zu", "hiragana_du"] {
            let item = module.item(withId: itemId)!
            for _ in 0..<20 {
                let q = module.makeQuestion(for: item, allItems: dakuonPool)
                let labels = q.options.map(\.label)
                XCTAssertEqual(Set(labels).count, 4, "\(itemId) 选项标签重复：\(labels)")
                XCTAssertEqual(labels.filter { $0 == item.primaryAnswer }.count, 1, "\(itemId) 正确读音只出现一次")
            }
        }
    }

    // MARK: 混淆组有效性

    func test_givenConfusionGroups_thenAllIdsResolveAndGroupsHaveAtLeastTwoMembers() {
        let groups = ContentPackLoader.loadConfusionGroups(moduleId: "kana_basic")
        XCTAssertFalse(groups.isEmpty, "混淆组内容包应存在")

        for group in groups {
            XCTAssertGreaterThanOrEqual(group.itemIds.count, 2, "\(group.id) 至少需要两个成员才能构成混淆")
            for id in group.itemIds {
                XCTAssertNotNil(module.item(withId: id), "\(group.id) 引用了不存在的 item：\(id)")
            }
        }
    }

    func test_givenConfusionDrill_whenAllScopes_thenEveryQuestionHasFourUniqueOptions() {
        for scope in [KanaPracticeScope.hiragana, .katakana, .mixed] {
            var settings = PracticeSettings()
            settings.scope = scope
            let context = PracticeContext(
                userId: "u", sessionType: .confusion, settings: settings,
                targetCount: 30, now: Date(), progressByItemId: [:]
            )
            let questions = module.generateQuestions(context: context)

            XCTAssertFalse(questions.isEmpty, "\(scope) 专项应有题")
            for q in questions {
                XCTAssertEqual(q.options.count, 4, "\(scope) \(q.itemId) 应有 4 个选项")
                XCTAssertEqual(Set(q.options.map(\.label)).count, 4, "\(scope) \(q.itemId) 选项标签重复")
                XCTAssertTrue(q.options.allSatisfy { !$0.label.isEmpty })
            }
        }
    }

    // MARK: 兜底一致性（id / 读音 / 显示文本三方一致）

    func test_givenBuiltInFallback_thenEveryItemMatchesPackByIdReadingAndDisplay() {
        let packById = Dictionary(uniqueKeysWithValues: items.map { ($0.id, $0) })

        for builtIn in KanaBasicModule.builtInItems() {
            guard let packed = packById[builtIn.id] else {
                XCTFail("兜底 item \(builtIn.id) 不在内容包中")
                continue
            }
            XCTAssertEqual(packed.primaryAnswer, builtIn.primaryAnswer, "\(builtIn.id) 读音漂移")
            XCTAssertEqual(packed.displayText, builtIn.displayText, "\(builtIn.id) 显示文本漂移")
        }
    }
}

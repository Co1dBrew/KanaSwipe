import XCTest
@testable import Remember_Japanese

/// 覆盖 PDM §10.9 内容包：bundle 加载、item_id 稳定性、清单/混淆组解码、失败回退。
final class ContentPackTests: XCTestCase {
    // 宿主单元测试里 Bundle.main 指向被测 App bundle。
    private var appBundle: Bundle { .main }
    // 测试自身 bundle，不含内容包资源，用于验证回退路径。
    private var testBundle: Bundle { Bundle(for: ContentPackTests.self) }

    func test_givenBundledPack_whenLoadItems_then208ItemsAcrossAllGroups() throws {
        let items = try XCTUnwrap(
            ContentPackLoader.loadItems(moduleId: "kana_basic", bundle: appBundle),
            "内容包 kana_basic_items.json 应打进 App bundle"
        )

        XCTAssertEqual(items.count, 208, "清音 92 + 浊音 40 + 半浊音 10 + 拗音 66")
        XCTAssertTrue(items.contains { $0.id == "hiragana_a" && $0.primaryAnswer == "a" })
        XCTAssertTrue(items.contains { $0.id == "katakana_shi" && $0.displayText == "シ" })
        XCTAssertTrue(items.contains { $0.id == "hiragana_ga" && $0.hasTag("dakuon") })
        XCTAssertTrue(items.contains { $0.id == "hiragana_kya" && $0.hasTag("youon") })
    }

    func test_givenBundledPack_whenLoadItems_thenContainsAllBuiltInSeionIdsUnchanged() {
        let loaded = ContentPackLoader.loadItems(moduleId: "kana_basic", bundle: appBundle) ?? []
        let loadedById = Dictionary(uniqueKeysWithValues: loaded.map { ($0.id, $0) })
        let builtIn = KanaBasicModule.builtInItems()

        // 内置兜底是清音安全子集；其每个 id 都必须在内容包中且读音一致，
        // 保证迁移/扩充不破坏既有用户进度（PDM §10.9）。
        for item in builtIn {
            XCTAssertEqual(loadedById[item.id]?.primaryAnswer, item.primaryAnswer, "\(item.id) 迁移后 id/读音必须不变")
        }
    }

    func test_givenBundledPack_whenLoadItems_thenMetadataPreservedForDistractors() {
        let loaded = ContentPackLoader.loadItems(moduleId: "kana_basic", bundle: appBundle) ?? []
        let ka = loaded.first { $0.id == "hiragana_ka" }

        // 干扰项按 row/column 分组，metadata 必须保留（PDM §8.2）。
        XCTAssertEqual(ka?.metadata["row"], "か行")
        XCTAssertEqual(ka?.metadata["column"], "あ段")
        XCTAssertEqual(ka?.metadata["kanaType"], "hiragana")
        XCTAssertEqual(ka?.metadata["katakanaPair"], "カ")
    }

    func test_givenBundledPack_whenLoadManifest_thenModuleIdMatches() {
        let manifest = ContentPackLoader.loadManifest(moduleId: "kana_basic", bundle: appBundle)

        XCTAssertEqual(manifest?.moduleId, "kana_basic")
        XCTAssertEqual(manifest?.version, "1.0.0")
        XCTAssertFalse(manifest?.contentFiles.isEmpty ?? true)
    }

    func test_givenBundledPack_whenLoadConfusionGroups_thenContainsShiChiTsu() {
        let groups = ContentPackLoader.loadConfusionGroups(moduleId: "kana_basic", bundle: appBundle)

        XCTAssertFalse(groups.isEmpty)
        XCTAssertTrue(groups.contains { $0.itemIds.contains("hiragana_shi") })
    }

    func test_givenBundleWithoutPack_whenContentService_thenFallsBackToBuiltIn() {
        // 测试 bundle 不含内容包资源，应回退到内置数据而不是空内容。
        let items = ContentService.items(
            moduleId: "kana_basic",
            fallback: { KanaBasicModule.builtInItems() },
            bundle: testBundle
        )
        XCTAssertEqual(items.count, 92, "内容包缺失时回退内置 92 条")
    }

    func test_givenMissingModule_whenLoadItems_thenNil() {
        XCTAssertNil(ContentPackLoader.loadItems(moduleId: "does_not_exist", bundle: appBundle))
    }
}

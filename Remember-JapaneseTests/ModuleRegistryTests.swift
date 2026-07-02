import XCTest
@testable import Remember_Japanese

/// 覆盖 PDM §10.3 / §9.2 模块注册表：目录完整、enabled 由 flag 驱动、Module Center 数据源正确。
final class ModuleRegistryTests: XCTestCase {
    func test_givenDefaultFlags_thenAllKnownModulesListedButOnlyKanaEnabled() {
        let registry = ModuleRegistry(flags: .default)

        XCTAssertEqual(registry.allModules.count, 5, "目录登记全部已知模块")
        XCTAssertEqual(registry.enabledModules.map(\.id), ["kana_basic"], "默认仅开放五十音")
    }

    func test_givenModuleDisabled_thenStillPresentInAllModulesAsDisabled() {
        let registry = ModuleRegistry(flags: .default)
        let vocab = registry.descriptor(for: "vocab_n5")

        XCTAssertNotNil(vocab, "未开放模块仍在目录中，用于展示“即将推出”")
        XCTAssertEqual(vocab?.isEnabled, false)
    }

    func test_givenCustomFlagsEnablingVocab_thenEnabledModulesIncludesVocab() {
        let flags = FeatureFlags(features: ["kana_basic": true, "vocab_n5": true])
        let registry = ModuleRegistry(flags: flags)

        let enabledIds = Set(registry.enabledModules.map(\.id))
        XCTAssertEqual(enabledIds, ["kana_basic", "vocab_n5"])
        XCTAssertTrue(registry.isEnabled("vocab_n5"))
    }

    func test_givenRegistry_whenDescriptorLookup_thenReturnsMatchingModule() {
        let registry = ModuleRegistry(flags: .default)
        XCTAssertEqual(registry.descriptor(for: "kana_basic")?.name, "五十音基础")
        XCTAssertNil(registry.descriptor(for: "unknown"))
    }
}

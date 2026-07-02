import XCTest
@testable import Remember_Japanese

/// 覆盖 PDM §10.10 功能开关：默认值、未知键、解码与回退。
final class FeatureFlagsTests: XCTestCase {
    func test_givenDefaultFlags_thenOnlyKanaBasicEnabled() {
        let flags = FeatureFlags.default

        XCTAssertTrue(flags.isEnabled("kana_basic"))
        XCTAssertFalse(flags.isEnabled("kana_listening"))
        XCTAssertFalse(flags.isEnabled("vocab_n5"))
        XCTAssertFalse(flags.isEnabled("writing_practice"))
        XCTAssertFalse(flags.isEnabled("cloud_sync"))
    }

    func test_givenUnknownKey_whenQueried_thenDisabledByDefault() {
        XCTAssertFalse(FeatureFlags.default.isEnabled("nonexistent_module"))
    }

    func test_givenValidJSON_whenDecoded_thenReflectsFlags() {
        let json = Data(#"{"features":{"kana_basic":true,"vocab_n5":true}}"#.utf8)
        let flags = FeatureFlags.decode(from: json)

        XCTAssertTrue(flags.isEnabled("kana_basic"))
        XCTAssertTrue(flags.isEnabled("vocab_n5"))
        XCTAssertFalse(flags.isEnabled("cloud_sync"))
    }

    func test_givenMalformedJSON_whenDecoded_thenFallsBackToDefault() {
        let flags = FeatureFlags.decode(from: Data("not json".utf8))
        XCTAssertEqual(flags, FeatureFlags.default)
    }
}

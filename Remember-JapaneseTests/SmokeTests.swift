import XCTest
@testable import Remember_Japanese

/// 冒烟测试：验证测试 target 能编译、能 @testable import 主模块、能实例化核心类型。
final class SmokeTests: XCTestCase {
    func test_givenFreshScheduler_whenInstantiated_thenConformsToProtocol() {
        let scheduler: ReviewScheduler = SimpleReviewScheduler()
        XCTAssertNotNil(scheduler)
    }

    func test_givenKanaModule_whenLoadItems_thenReturnsNonEmpty() {
        let module = KanaBasicModule()
        XCTAssertFalse(module.loadItems().isEmpty)
    }
}

import XCTest
@testable import Remember_Japanese

/// 覆盖 PDM §13.4 / §14.2：掌握状态判定与非颜色提示（每个状态有独立 SF Symbol）。
final class MasteryStatusTests: XCTestCase {
    func test_givenEachStatus_thenHasDistinctSystemImage() {
        let images = MasteryStatus.allCasesForTest.map(\.systemImage)
        XCTAssertEqual(Set(images).count, images.count, "每个状态的图标应各不相同，才能非颜色区分")
        XCTAssertFalse(images.contains(""))
    }

    func test_givenUnseen_thenStatusIsNew() {
        let p = Fixture.progress(itemId: "hiragana_a", seenCount: 0)
        XCTAssertEqual(p.status, .new)
        XCTAssertEqual(p.status.systemImage, "circle.dashed")
    }

    func test_givenLevelFive_thenStatusMasteredEvenIfPreviouslyWrong() {
        let p = Fixture.progress(itemId: "hiragana_a", seenCount: 10, correctCount: 7, wrongCount: 3, masteryLevel: 5)
        XCTAssertEqual(p.status, .mastered, "等级 5 优先判为已掌握，与易错互斥")
    }

    func test_givenLowAccuracyAndWrong_thenStatusFragile() {
        let p = Fixture.progress(itemId: "hiragana_a", seenCount: 4, correctCount: 1, wrongCount: 3, masteryLevel: 1)
        XCTAssertEqual(p.status, .fragile)
        XCTAssertEqual(p.status.systemImage, "exclamationmark.triangle.fill")
    }
}

private extension MasteryStatus {
    // 显式列出，避免依赖 CaseIterable（该枚举未声明）。
    static var allCasesForTest: [MasteryStatus] { [.new, .learning, .fragile, .mastered] }
}

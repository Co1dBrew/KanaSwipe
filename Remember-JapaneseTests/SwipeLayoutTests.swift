import XCTest
@testable import Remember_Japanese

/// 练习页布局纯函数：在各类屏幕的「滑动区可用尺寸」下都不溢出，且大屏会放大。
final class SwipeLayoutTests: XCTestCase {
    /// 滑动区可用尺寸（已扣除页眉、页脚、边距的近似值）。
    private let sizes: [(name: String, size: CGSize)] = [
        ("iPhone SE 竖屏", CGSize(width: 284, height: 330)),
        ("iPhone 17 竖屏", CGSize(width: 366, height: 520)),
        ("iPhone 17 横屏（左右分栏）", CGSize(width: 480, height: 290)),
        ("折叠屏外屏（推算）", CGSize(width: 430, height: 390)),
        ("折叠屏内屏（推算，小）", CGSize(width: 590, height: 600)),
        ("折叠屏内屏（推算，大）", CGSize(width: 633, height: 660)),
        ("iPad 竖屏", CGSize(width: 780, height: 880)),
        ("极矮", CGSize(width: 500, height: 150)),
        ("极窄", CGSize(width: 180, height: 600)),
    ]

    func testNeverOverflowsAvailableSize() {
        for (name, size) in sizes {
            let layout = SwipeLayout.make(size: size)
            XCTAssertLessThanOrEqual(layout.totalHeight, size.height + 0.5, "\(name) 纵向溢出")
            XCTAssertGreaterThanOrEqual(layout.cardSize, 0, name)
            // 宽度：侧边选项有 56pt 下限，只有极窄容器才可能放不下。
            if size.width >= 56 * 2 + 28 {
                XCTAssertLessThanOrEqual(layout.totalWidth, size.width + 0.5, "\(name) 横向溢出")
            }
        }
    }

    func testOptionHeightKeepsMinimumHitTarget() {
        for (name, size) in sizes {
            XCTAssertGreaterThanOrEqual(SwipeLayout.make(size: size).optionHeight, 44, name)
        }
    }

    func testShortScreenIsHeightConstrained() {
        // 外屏：仅按宽度算会得到 ~248pt 卡片并纵向溢出；现在整体必须落在可用高度内。
        let size = CGSize(width: 430, height: 330)
        let layout = SwipeLayout.make(size: size)
        XCTAssertLessThan(layout.cardSize, 248)
        XCTAssertLessThanOrEqual(layout.totalHeight, size.height + 0.5)
    }

    func testLargeScreenScalesUp() {
        let phone = SwipeLayout.make(size: CGSize(width: 366, height: 520))
        let inner = SwipeLayout.make(size: CGSize(width: 590, height: 600))
        XCTAssertGreaterThan(inner.cardSize, 320)
        XCTAssertGreaterThan(inner.cardSize, phone.cardSize)
        XCTAssertGreaterThan(inner.optionHeight, SwipeLayout.baseOptionHeight)
        XCTAssertGreaterThan(inner.sideWidth, 78)
    }

    func testCardSizeIsCapped() {
        let layout = SwipeLayout.make(size: CGSize(width: 1200, height: 1200))
        XCTAssertEqual(layout.cardSize, SwipeLayout.maxCardSize)
    }

    func testExitOffsetClearsContainer() {
        let container = CGSize(width: 669, height: 951)
        for direction in SwipeDirection.allCases {
            let offset = SwipeLayout.exitOffset(for: direction, container: container)
            switch direction {
            case .left: XCTAssertLessThanOrEqual(offset.width, -container.width)
            case .right: XCTAssertGreaterThanOrEqual(offset.width, container.width)
            case .up: XCTAssertLessThanOrEqual(offset.height, -container.height)
            case .down: XCTAssertGreaterThanOrEqual(offset.height, container.height)
            }
        }
        // 容器尺寸未知时不小于旧的固定位移。
        XCTAssertGreaterThanOrEqual(SwipeLayout.exitOffset(for: .right, container: .zero).width, 320)
        XCTAssertGreaterThanOrEqual(SwipeLayout.exitOffset(for: .down, container: .zero).height, 420)
    }
}

final class SpeedCountdownClockTests: XCTestCase {
    private let t0 = Date(timeIntervalSince1970: 1_000)

    func testNewQuestionResetsToFullLimit() {
        var clock = SpeedCountdownClock()
        clock.sync(questionID: "q1", limit: 3, now: t0)
        XCTAssertEqual(clock.remaining, 3)
        XCTAssertFalse(clock.isRunning)
    }

    func testPauseKeepsRemainingTimeAcrossBackground() {
        var clock = SpeedCountdownClock()
        clock.sync(questionID: "q1", limit: 3, now: t0)
        clock.resume(now: t0)
        // 走了 1 秒后退到后台：结算并停表。
        clock.sync(questionID: "q1", limit: 3, now: t0.addingTimeInterval(1))
        XCTAssertEqual(clock.remaining, 2, accuracy: 0.001)
        XCTAssertFalse(clock.isRunning)
        // 后台停留 60 秒后回来：停表期间不扣时间。
        clock.sync(questionID: "q1", limit: 3, now: t0.addingTimeInterval(61))
        XCTAssertEqual(clock.remaining, 2, accuracy: 0.001)
        clock.resume(now: t0.addingTimeInterval(61))
        XCTAssertTrue(clock.isRunning)
    }

    func testRemainingNeverNegativeAndNextQuestionResets() {
        var clock = SpeedCountdownClock()
        clock.sync(questionID: "q1", limit: 3, now: t0)
        clock.resume(now: t0)
        clock.sync(questionID: "q1", limit: 3, now: t0.addingTimeInterval(10))
        XCTAssertEqual(clock.remaining, 0)
        clock.sync(questionID: "q2", limit: 3, now: t0.addingTimeInterval(10))
        XCTAssertEqual(clock.remaining, 3)
    }
}

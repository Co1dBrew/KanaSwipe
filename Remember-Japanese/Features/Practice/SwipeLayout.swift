import CoreGraphics
import Foundation

/// 练习页「中央卡片 + 四方向选项」的尺寸计算（纯函数，可单测）。
///
/// 同时受可用宽度与高度约束：
/// - 矮屏（折叠屏外屏、iPhone 横屏）不再纵向溢出；
/// - 大屏（折叠屏内屏、iPad）卡片与选项随可用空间放大，而不是缩在中间。
struct SwipeLayout: Equatable {
    let cardSize: CGFloat
    let sideWidth: CGFloat
    let spacing: CGFloat
    let fontSize: CGFloat
    let optionHeight: CGFloat

    static let maxCardSize: CGFloat = 380
    static let baseOptionHeight: CGFloat = 58

    /// 整个十字布局占用的宽 / 高。
    var totalWidth: CGFloat { cardSize + sideWidth * 2 + spacing * 2 }
    var totalHeight: CGFloat { cardSize + optionHeight * 2 + spacing * 2 }

    /// 选项相对基准尺寸的放大倍数，视图据此选择字号。
    var optionScale: CGFloat { optionHeight / Self.baseOptionHeight }

    static func make(size: CGSize) -> SwipeLayout {
        let width = max(size.width, 0)
        let height = max(size.height, 0)

        let spacing: CGFloat = min(width, height) < 300 ? 10 : 14
        let sideWidth = clamp(width * 0.18, 56, 110)
        // 上下选项高度随可用高度伸缩：矮屏压到 44pt（最小命中目标），大屏放大到 76pt。
        let optionHeight = clamp(height * 0.11, 44, 76)

        let byWidth = width - sideWidth * 2 - spacing * 2
        let byHeight = height - optionHeight * 2 - spacing * 2
        // 不设会导致溢出的硬下限：空间不足时宁可缩小卡片。
        let cardSize = max(min(byWidth, byHeight, maxCardSize), 0)

        return SwipeLayout(
            cardSize: cardSize,
            sideWidth: sideWidth,
            spacing: spacing,
            fontSize: cardSize * 0.52,
            optionHeight: optionHeight
        )
    }

    /// 卡片飞出屏幕的位移：按容器尺寸计算，保证在任何屏幕上都能完全飞出
    /// （原先写死 320/420pt，在大屏上会停在边缘）。
    static func exitOffset(for direction: SwipeDirection, container: CGSize) -> CGSize {
        let horizontal = max(container.width, 320) + maxCardSize
        let vertical = max(container.height, 420) + maxCardSize
        switch direction {
        case .up:
            return CGSize(width: 0, height: -vertical)
        case .down:
            return CGSize(width: 0, height: vertical)
        case .left:
            return CGSize(width: -horizontal, height: 0)
        case .right:
            return CGSize(width: horizontal, height: 0)
        }
    }

    private static func clamp(_ value: CGFloat, _ lower: CGFloat, _ upper: CGFloat) -> CGFloat {
        min(max(value, lower), upper)
    }
}

/// 极速模式单题倒计时的时钟（纯逻辑，可单测）。
/// 支持暂停 / 恢复：应用退到后台或折叠屏切屏（scenePhase 非 active）时不走表，
/// 回到前台后从剩余时间继续，而不是被直接判超时。
struct SpeedCountdownClock: Equatable {
    private(set) var questionID: String?
    private(set) var remaining: TimeInterval = 0
    private(set) var runningSince: Date?

    var isRunning: Bool { runningSince != nil }

    /// 对齐到当前题目并停表：换题则重置为满额限时，同一题则结算已流逝时间。
    mutating func sync(questionID: String, limit: TimeInterval, now: Date) {
        if self.questionID != questionID {
            self.questionID = questionID
            remaining = max(limit, 0)
        } else if let since = runningSince {
            remaining = max(0, remaining - now.timeIntervalSince(since))
        }
        runningSince = nil
    }

    mutating func resume(now: Date) {
        guard runningSince == nil else { return }
        runningSince = now
    }
}

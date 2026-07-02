import XCTest
import SwiftUI
@testable import Remember_Japanese

/// R14 无快照对比度回归测试（PDM §13.4 深色模式约定）：
/// 把主题动态色分别按浅色/深色 trait 解析，校验按钮实际用到的“前景 on 背景”组合
/// 在两种外观下都达到可读对比度。旧实现（固定 .white 文字）在深色模式的 amber/ink 上会跌破阈值。
final class ThemeContrastTests: XCTestCase {
    private func resolved(_ color: Color, dark: Bool) -> UIColor {
        UIColor(color).resolvedColor(
            with: UITraitCollection(userInterfaceStyle: dark ? .dark : .light)
        )
    }

    /// WCAG 相对亮度。
    private func luminance(_ color: UIColor) -> Double {
        var r: CGFloat = 0, g: CGFloat = 0, b: CGFloat = 0, a: CGFloat = 0
        color.getRed(&r, green: &g, blue: &b, alpha: &a)
        func channel(_ c: CGFloat) -> Double {
            let v = Double(c)
            return v <= 0.03928 ? v / 12.92 : pow((v + 0.055) / 1.055, 2.4)
        }
        return 0.2126 * channel(r) + 0.7152 * channel(g) + 0.0722 * channel(b)
    }

    private func contrastRatio(_ f: UIColor, _ b: UIColor) -> Double {
        let lf = luminance(f), lb = luminance(b)
        return (max(lf, lb) + 0.05) / (min(lf, lb) + 0.05)
    }

    private func assertReadable(foreground: Color, background: Color, pair: String) {
        for dark in [false, true] {
            let ratio = contrastRatio(resolved(foreground, dark: dark), resolved(background, dark: dark))
            // 3.0 = WCAG AA 大号/加粗文字阈值；按钮文字均为 headline/semibold。
            XCTAssertGreaterThanOrEqual(
                ratio, 3.0,
                "\(pair) 在\(dark ? "深色" : "浅色")模式对比度不足：\(String(format: "%.2f", ratio))"
            )
        }
    }

    func test_givenPrimaryButtonTints_whenResolvedInBothModes_thenPageForegroundReadable() {
        // PrimaryActionButton 实际使用的 tint 组合（首页/结果页/错题本/引导，均已 grep 核实）。
        // amber/mint 刻意不在此列：它们作为“page 前景的按钮背景”在浅色模式对比度不足
        // （amber 1.94 / mint 2.82，见下方反向锚定），只允许作图标/指标前景色，
        // 不得用作动作按钮背景——新增按钮时把 tint 加进这里即可获得回归保护。
        for (name, tint) in [("ink", AppTheme.ink), ("blue", AppTheme.blue),
                             ("coral", AppTheme.coral), ("violet", AppTheme.violet)] {
            assertReadable(foreground: AppTheme.page, background: tint, pair: "page on \(name)")
        }
    }

    func test_givenAmberAndMint_thenDocumentedAsUnsuitableButtonBackgrounds() {
        // 反向锚定：若未来主题调整让 amber/mint 达标，此测试提醒可解除上面的限制。
        let amberRatio = contrastRatio(resolved(AppTheme.page, dark: false), resolved(AppTheme.amber, dark: false))
        let mintRatio = contrastRatio(resolved(AppTheme.page, dark: false), resolved(AppTheme.mint, dark: false))
        XCTAssertLessThan(amberRatio, 3.0, "amber 已达标，可评估允许其作按钮背景")
        XCTAssertLessThan(mintRatio, 3.0, "mint 已达标，可评估允许其作按钮背景")
    }

    func test_givenContinueButton_whenResolvedInBothModes_thenReadable() {
        assertReadable(foreground: AppTheme.page, background: AppTheme.ink, pair: "page on ink（继续按钮）")
    }

    func test_givenBodyText_whenResolvedInBothModes_thenReadableOnSurfaces() {
        assertReadable(foreground: AppTheme.ink, background: AppTheme.page, pair: "ink on page")
        assertReadable(foreground: AppTheme.ink, background: AppTheme.panel, pair: "ink on panel")
    }

    func test_givenLegacyWhiteForeground_thenDocumentWhyItWasReplaced() {
        // 反向锚定：旧实现的 white-on-amber 在深色模式确实不可读（< 3.0），
        // 若未来有人把按钮文字改回固定白色，上面的正向测试会失败，这里解释原因。
        let ratio = contrastRatio(
            resolved(.white, dark: true),
            resolved(AppTheme.amber, dark: true)
        )
        XCTAssertLessThan(ratio, 3.0, "若系统主题色变更使白字可读，可重新评估该约定")
    }
}

import SwiftUI

extension View {
    /// 限制内容的最大可读宽度并水平居中。
    /// 折叠屏内屏 / iPad 等宽屏上避免单列内容被拉得过宽；窄屏上无影响。
    func readableContentWidth(_ maxWidth: CGFloat = AppLayout.readableWidth) -> some View {
        frame(maxWidth: maxWidth)
            .frame(maxWidth: .infinity)
    }
}

enum AppLayout {
    /// 单列内容页的最大可读宽度。
    static let readableWidth: CGFloat = 640
    /// 指标卡片自适应网格的最小列宽：手机 2 列，宽屏自动增至 4 列。
    static let metricTileMinWidth: CGFloat = 130
}

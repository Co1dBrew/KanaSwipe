import SwiftUI
import UIKit

enum AppTheme {
    // 所有颜色按系统浅色/深色外观自适应，避免深色模式下出现“有的地方黑、有的地方白”的不一致。
    static let ink = dynamic(
        light: UIColor(red: 0.11, green: 0.13, blue: 0.18, alpha: 1),
        dark: UIColor(red: 0.95, green: 0.96, blue: 0.97, alpha: 1)
    )
    static let secondaryInk = dynamic(
        light: UIColor(red: 0.39, green: 0.42, blue: 0.49, alpha: 1),
        dark: UIColor(red: 0.64, green: 0.67, blue: 0.72, alpha: 1)
    )
    static let page = dynamic(
        light: UIColor(red: 0.97, green: 0.98, blue: 0.97, alpha: 1),
        dark: UIColor(red: 0.07, green: 0.08, blue: 0.10, alpha: 1)
    )
    static let panel = dynamic(
        light: UIColor.white,
        dark: UIColor(red: 0.14, green: 0.15, blue: 0.18, alpha: 1)
    )
    static let mint = dynamic(
        light: UIColor(red: 0.22, green: 0.66, blue: 0.49, alpha: 1),
        dark: UIColor(red: 0.40, green: 0.82, blue: 0.63, alpha: 1)
    )
    static let coral = dynamic(
        light: UIColor(red: 0.88, green: 0.32, blue: 0.29, alpha: 1),
        dark: UIColor(red: 0.99, green: 0.49, blue: 0.45, alpha: 1)
    )
    static let blue = dynamic(
        light: UIColor(red: 0.20, green: 0.45, blue: 0.86, alpha: 1),
        dark: UIColor(red: 0.45, green: 0.65, blue: 1.00, alpha: 1)
    )
    static let amber = dynamic(
        light: UIColor(red: 0.93, green: 0.66, blue: 0.25, alpha: 1),
        dark: UIColor(red: 0.99, green: 0.76, blue: 0.38, alpha: 1)
    )
    static let violet = dynamic(
        light: UIColor(red: 0.46, green: 0.36, blue: 0.75, alpha: 1),
        dark: UIColor(red: 0.68, green: 0.58, blue: 0.95, alpha: 1)
    )
    static let line = dynamic(
        light: UIColor.black.withAlphaComponent(0.08),
        dark: UIColor.white.withAlphaComponent(0.14)
    )

    private static func dynamic(light: UIColor, dark: UIColor) -> Color {
        Color(UIColor { traits in
            traits.userInterfaceStyle == .dark ? dark : light
        })
    }
}

extension Double {
    var percentText: String {
        "\(Int((self * 100).rounded()))%"
    }
}

extension Int {
    var secondsText: String {
        guard self > 0 else { return "--" }
        let seconds = Double(self) / 1_000
        return String(format: "%.1fs", seconds)
    }
}

extension TimeInterval {
    var compactDurationText: String {
        let totalSeconds = max(Int(self.rounded()), 0)
        let minutes = totalSeconds / 60
        let seconds = totalSeconds % 60
        if minutes > 0 {
            return "\(minutes)m \(seconds)s"
        }
        return "\(seconds)s"
    }
}

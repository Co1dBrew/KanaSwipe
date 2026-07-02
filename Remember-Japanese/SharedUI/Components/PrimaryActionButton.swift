import SwiftUI

struct PrimaryActionButton: View {
    let title: String
    let systemImage: String
    var tint: Color = AppTheme.ink

    var body: some View {
        HStack(spacing: 10) {
            Image(systemName: systemImage)
                .font(.headline)
            Text(title)
                .font(.headline)
                .lineLimit(1)
                .minimumScaleFactor(0.82)
        }
        // page 在浅色模式≈白、深色模式≈黑：深色模式的 tint 都是提亮变体（如 amber），
        // 固定白字对比度不足，page 与两种模式的 tint 都保持可读。
        .foregroundStyle(AppTheme.page)
        .frame(maxWidth: .infinity)
        .frame(height: 54)
        .background(tint, in: RoundedRectangle(cornerRadius: 8))
        .accessibilityElement(children: .combine)
    }
}

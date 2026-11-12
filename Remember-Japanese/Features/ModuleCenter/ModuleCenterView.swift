import SwiftUI

/// 模块中心（PDM §9.2 / §10.3）：由模块注册表数据驱动。
/// 已开放模块可进入练习；未开放模块显示“即将推出”，不可点。
struct ModuleCenterView: View {
    let registry: ModuleRegistry

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 12) {
                Text("已开放 \(registry.enabledModules.count) 个模块，更多正在路上。")
                    .font(.subheadline)
                    .foregroundStyle(AppTheme.secondaryInk)
                    .padding(.bottom, 2)

                ForEach(registry.allModules) { module in
                    moduleRow(module)
                }
            }
            .padding(18)
            .readableContentWidth()
        }
        .background(AppTheme.page.ignoresSafeArea())
        .navigationTitle("模块中心")
    }

    @ViewBuilder
    private func moduleRow(_ module: ModuleDescriptor) -> some View {
        if module.isEnabled {
            NavigationLink(value: AppRoute.practice(moduleId: module.id, sessionType: .daily)) {
                rowContent(module)
            }
            .buttonStyle(.plain)
        } else {
            rowContent(module)
                .accessibilityHint("即将推出")
        }
    }

    private func rowContent(_ module: ModuleDescriptor) -> some View {
        HStack(spacing: 14) {
            Image(systemName: module.systemImage)
                .font(.title2)
                .foregroundStyle(module.isEnabled ? tint(for: module.id) : AppTheme.secondaryInk.opacity(0.5))
                .frame(width: 44, height: 44)
                .background(
                    (module.isEnabled ? tint(for: module.id) : AppTheme.secondaryInk).opacity(0.12),
                    in: RoundedRectangle(cornerRadius: 10)
                )

            VStack(alignment: .leading, spacing: 4) {
                Text(module.name)
                    .font(.headline)
                    .foregroundStyle(module.isEnabled ? AppTheme.ink : AppTheme.secondaryInk)
                Text(module.subtitle)
                    .font(.subheadline)
                    .foregroundStyle(AppTheme.secondaryInk)
                    .lineLimit(1)
                    .minimumScaleFactor(0.8)
            }

            Spacer()

            if module.isEnabled {
                Image(systemName: "chevron.right")
                    .font(.caption.weight(.bold))
                    .foregroundStyle(AppTheme.secondaryInk)
            } else {
                Text("即将推出")
                    .font(.caption2.weight(.semibold))
                    .foregroundStyle(AppTheme.secondaryInk)
                    .padding(.horizontal, 8)
                    .padding(.vertical, 4)
                    .background(AppTheme.secondaryInk.opacity(0.12), in: Capsule())
            }
        }
        .padding(14)
        .frame(maxWidth: .infinity)
        .background(AppTheme.panel, in: RoundedRectangle(cornerRadius: 12))
        .overlay(
            RoundedRectangle(cornerRadius: 12)
                .stroke(AppTheme.line, lineWidth: 1)
        )
        .opacity(module.isEnabled ? 1 : 0.7)
    }

    private func tint(for id: String) -> Color {
        switch id {
        case "kana_basic": return AppTheme.blue
        case "kana_listening": return AppTheme.mint
        case "vocab_n5": return AppTheme.violet
        case "writing_practice": return AppTheme.amber
        case "cloud_sync": return AppTheme.coral
        default: return AppTheme.secondaryInk
        }
    }
}

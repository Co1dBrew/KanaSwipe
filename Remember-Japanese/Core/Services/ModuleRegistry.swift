import Foundation

/// 模块中心展示用的模块描述（UI 无关：不含 SwiftUI 颜色，图标用 SF Symbol 名字符串）。
struct ModuleDescriptor: Identifiable, Hashable {
    let id: String          // module_id
    let name: String
    let subtitle: String
    let systemImage: String
    let isEnabled: Bool      // 由 Feature Flag 解析得出
}

/// 模块注册表（PDM §10.3 / §9.2）：集中登记所有已知学习模块，
/// 是否展示由 Feature Flag 决定，Module Center / 首页据此数据驱动，不再硬编码未来模块。
struct ModuleRegistry {
    private let flags: FeatureFlags

    init(flags: FeatureFlags = .load()) {
        self.flags = flags
    }

    /// 全部已知模块（含未开放），enabled 由 flag 解析。
    var allModules: [ModuleDescriptor] {
        Self.catalog.map { entry in
            ModuleDescriptor(
                id: entry.id,
                name: entry.name,
                subtitle: entry.subtitle,
                systemImage: entry.systemImage,
                isEnabled: flags.isEnabled(entry.id)
            )
        }
    }

    /// 仅已开放的模块（首页/练习入口应只依赖这个集合）。
    var enabledModules: [ModuleDescriptor] {
        allModules.filter(\.isEnabled)
    }

    func descriptor(for id: String) -> ModuleDescriptor? {
        allModules.first { $0.id == id }
    }

    func isEnabled(_ id: String) -> Bool {
        flags.isEnabled(id)
    }

    /// 模块目录（PDM §10.3 示例模块）。新增模块只在此登记一次。
    private static let catalog: [(id: String, name: String, subtitle: String, systemImage: String)] = [
        ("kana_basic", "五十音基础", "看假名，滑动选读音", "character.book.closed.fill"),
        ("kana_listening", "听音辨假名", "听发音，选出对应假名", "ear.fill"),
        ("vocab_n5", "N5 词汇", "常用词汇与例词记忆", "text.book.closed.fill"),
        ("writing_practice", "假名书写", "笔顺演示与描红练习", "pencil.and.outline"),
        ("cloud_sync", "云同步", "多设备学习进度同步", "icloud.fill")
    ]
}

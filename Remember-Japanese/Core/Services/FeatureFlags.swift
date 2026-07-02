import Foundation

/// 功能开关（PDM §10.10）：控制模块显隐与灰度，为接入第二个模块做前置准备（§26.5）。
/// MVP 用本地 Swift 默认值 + 可选 bundle JSON；后续可平滑替换为远程配置。
struct FeatureFlags: Codable, Equatable {
    var features: [String: Bool]

    func isEnabled(_ key: String) -> Bool {
        features[key] ?? false
    }

    /// 当前默认：仅 `kana_basic` 开放，其余模块预留但关闭（PDM §10.10 示例）。
    static let `default` = FeatureFlags(features: [
        "kana_basic": true,
        "kana_listening": false,
        "vocab_n5": false,
        "writing_practice": false,
        "cloud_sync": false
    ])

    /// 从数据解码；失败或缺失回退默认，保证不因配置问题崩溃或隐藏核心模块。
    static func decode(from data: Data) -> FeatureFlags {
        (try? JSONDecoder().decode(FeatureFlags.self, from: data)) ?? .default
    }

    /// 从 bundle 中的 `feature_flags.json` 加载；不存在时回退默认值。
    static func load(bundle: Bundle = .main) -> FeatureFlags {
        guard
            let url = bundle.url(forResource: "feature_flags", withExtension: "json"),
            let data = try? Data(contentsOf: url)
        else {
            return .default
        }
        return decode(from: data)
    }
}

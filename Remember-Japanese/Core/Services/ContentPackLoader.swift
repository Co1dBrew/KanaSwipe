import Foundation

/// 内容包清单（PDM §10.9 manifest.json）。
struct ContentPackManifest: Codable, Equatable {
    let moduleId: String
    let moduleName: String
    let version: String
    let locale: String
    let supportedQuestionTypes: [String]
    let contentFiles: [String]
}

/// 易混淆组（PDM §8.3 / §15.4），供后续“易混淆专项”使用。
struct ConfusionGroup: Codable, Equatable, Identifiable {
    let id: String
    let reason: String
    let itemIds: [String]
}

struct ConfusionGroups: Codable, Equatable {
    let groups: [ConfusionGroup]
}

/// 从 App bundle 读取内容包（PDM §10.9）。
/// 资源采用 `<moduleId>_<file>.json` 命名，扁平放入 bundle。全部失败安全：出错返回 nil。
enum ContentPackLoader {
    static func loadItems(moduleId: String, bundle: Bundle = .main) -> [LearningItem]? {
        decode([LearningItem].self, resource: "\(moduleId)_items", bundle: bundle)
    }

    static func loadManifest(moduleId: String, bundle: Bundle = .main) -> ContentPackManifest? {
        decode(ContentPackManifest.self, resource: "\(moduleId)_manifest", bundle: bundle)
    }

    static func loadConfusionGroups(moduleId: String, bundle: Bundle = .main) -> [ConfusionGroup] {
        decode(ConfusionGroups.self, resource: "\(moduleId)_confusion", bundle: bundle)?.groups ?? []
    }

    private static func decode<T: Decodable>(_ type: T.Type, resource: String, bundle: Bundle) -> T? {
        guard
            let url = bundle.url(forResource: resource, withExtension: "json"),
            let data = try? Data(contentsOf: url)
        else {
            return nil
        }
        return try? JSONDecoder().decode(type, from: data)
    }
}

/// 内容访问入口（PDM §10.4 / §11.2 Services）：优先内容包，失败回退内置数据，避免崩溃或空内容。
struct ContentService {
    /// fallback 显式标注 @MainActor：调用方传入的兜底函数（如 `KanaBasicModule.builtInItems`）
    /// 在默认 MainActor 隔离下也是 MainActor 函数，参数类型一致才不会产生 Swift 6 并发警告。
    static func items(
        moduleId: String,
        fallback: @MainActor () -> [LearningItem],
        bundle: Bundle = .main
    ) -> [LearningItem] {
        if let loaded = ContentPackLoader.loadItems(moduleId: moduleId, bundle: bundle), !loaded.isEmpty {
            return loaded
        }
        return fallback()
    }
}

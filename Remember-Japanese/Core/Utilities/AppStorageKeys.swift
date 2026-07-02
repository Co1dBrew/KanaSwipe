import Foundation

/// @AppStorage 键集中定义：多个 View 共享同一 UserDefaults 键时避免字符串漂移。
/// （学习数据与练习设置不走这里——它们由 LocalLearningStore 统一管理。）
enum AppStorageKeys {
    /// 新手引导完成标记（PDM §6.2）。View 层 UX 状态，与学习数据解耦，
    /// 因此放 UserDefaults.standard 而非 LocalLearningStore。
    static let hasCompletedOnboarding = "hasCompletedOnboarding"
}

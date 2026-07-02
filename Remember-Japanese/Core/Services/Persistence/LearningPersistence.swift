import Foundation

/// 学习数据的整体快照：store 启动时一次性加载进内存（数据规模为单用户学习记录，MVP 可承受），
/// 之后通过增量接口写入。userId 属于数据的一部分（PDM §15.8：本地匿名用户也有稳定 id）。
struct LearningSnapshot {
    var userId: String
    var progressByItemId: [String: UserItemProgress]
    var attempts: [PracticeAttempt]
    var sessions: [PracticeSession]

    static func fresh() -> LearningSnapshot {
        LearningSnapshot(userId: UUID().uuidString, progressByItemId: [:], attempts: [], sessions: [])
    }
}

/// 练习设置的持久化后端。设置体量小、读写频繁且已有容错解码，与学习数据分开抽象，
/// 迁移学习数据时不必搬动设置（P10 渐进迁移边界）。
protocol SettingsPersisting {
    func loadSettings() -> PracticeSettings?
    func saveSettings(_ settings: PracticeSettings)
}

/// 学习数据（进度/答题/会话）的持久化后端（P10 Repository 抽象）。
/// 写入是增量接口：UserDefaults 后端在镜像上整体回写（与旧行为一致），
/// SwiftData 后端可做真正的逐条插入，解决 attempts 无限增长时每答一题全量重编码的问题。
protocol LearningDataPersisting {
    /// nil 表示后端尚无数据（首启或等待迁移）。
    func load() -> LearningSnapshot?
    /// 整体替换：首启初始化、一次性迁移、重置学习数据时使用。
    func replaceAll(_ snapshot: LearningSnapshot)
    func appendAttempt(_ attempt: PracticeAttempt)
    func upsertProgress(_ progress: UserItemProgress)
    func appendSession(_ session: PracticeSession)
}

/// 一次性数据迁移：目标后端为空且源后端有数据时整体搬运。
/// 源数据保留不删（回滚备份）；目标一旦有数据（含重置后的空快照）就不会重复迁移。
enum LearningDataMigrator {
    @discardableResult
    static func migrateIfNeeded(from source: LearningDataPersisting, to target: LearningDataPersisting) -> Bool {
        guard target.load() == nil, let existing = source.load() else { return false }
        target.replaceAll(existing)
        return true
    }
}

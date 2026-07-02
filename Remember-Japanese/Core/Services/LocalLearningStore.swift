import Foundation
import Combine

/// 学习数据的可观察门面：内存中持有全量状态供 SwiftUI/统计使用，
/// 持久化委托给注入的后端（P10 Repository 抽象——业务层不再直接依赖 UserDefaults）。
final class LocalLearningStore: ObservableObject {
    @Published var settings: PracticeSettings {
        didSet { settingsPersistence.saveSettings(settings) }
    }

    @Published private(set) var userId: String
    @Published private(set) var progressByItemId: [String: UserItemProgress]
    @Published private(set) var attempts: [PracticeAttempt]
    @Published private(set) var sessions: [PracticeSession]

    private let settingsPersistence: SettingsPersisting
    private let dataPersistence: LearningDataPersisting

    /// 依赖注入主初始化器：设置与学习数据可分别指定后端。
    init(settingsPersistence: SettingsPersisting, dataPersistence: LearningDataPersisting) {
        self.settingsPersistence = settingsPersistence
        self.dataPersistence = dataPersistence

        self.settings = settingsPersistence.loadSettings() ?? PracticeSettings()

        if let snapshot = dataPersistence.load() {
            userId = snapshot.userId
            progressByItemId = snapshot.progressByItemId
            attempts = snapshot.attempts
            sessions = snapshot.sessions
        } else {
            let fresh = LearningSnapshot.fresh()
            userId = fresh.userId
            progressByItemId = [:]
            attempts = []
            sessions = []
            // 立即落盘，保证匿名 userId 跨启动稳定。
            dataPersistence.replaceAll(fresh)
        }

        // 容错解码补齐新字段后立即回写，与抽象前行为一致。
        settingsPersistence.saveSettings(settings)
    }

    /// UserDefaults 后端（测试与迁移源使用；生产走 `init()`）。
    convenience init(userDefaults: UserDefaults) {
        let persistence = UserDefaultsPersistence(userDefaults: userDefaults)
        self.init(settingsPersistence: persistence, dataPersistence: persistence)
    }

    /// 生产入口（P10-Step2）：学习数据走 SwiftData（真增量写入），设置仍留 UserDefaults；
    /// 首启自动从 UserDefaults 一次性迁移旧学习数据（源数据保留作回滚备份）。
    /// SwiftData 容器创建失败时整体回退 UserDefaults 后端，保证可用性不回退。
    convenience init() {
        let userDefaultsBackend = UserDefaultsPersistence(userDefaults: .standard)

        if let swiftData = try? SwiftDataPersistence() {
            LearningDataMigrator.migrateIfNeeded(from: userDefaultsBackend, to: swiftData)
            self.init(settingsPersistence: userDefaultsBackend, dataPersistence: swiftData)
        } else {
            self.init(settingsPersistence: userDefaultsBackend, dataPersistence: userDefaultsBackend)
        }
    }

    /// 是否已有学习记录——用于判断是否老用户，避免对老用户重复显示新手引导（PDM §6.2）。
    var hasLearningData: Bool {
        !attempts.isEmpty || !progressByItemId.isEmpty
    }

    func progress(for item: LearningItem) -> UserItemProgress {
        progressByItemId[item.id] ?? UserItemProgress.fresh(userId: userId, item: item)
    }

    func progress(moduleId: String? = nil) -> [UserItemProgress] {
        let values = Array(progressByItemId.values)
        guard let moduleId else { return values }
        return values.filter { $0.moduleId == moduleId }
    }

    func recordAttempt(_ attempt: PracticeAttempt, progress updatedProgress: UserItemProgress) {
        attempts.append(attempt)
        progressByItemId[updatedProgress.itemId] = updatedProgress
        dataPersistence.appendAttempt(attempt)
        dataPersistence.upsertProgress(updatedProgress)
    }

    func finishSession(_ session: PracticeSession) {
        sessions.append(session)
        dataPersistence.appendSession(session)
    }

    func resetLearningData(keepingSettings: Bool = true) {
        let fresh = LearningSnapshot.fresh()
        userId = fresh.userId
        progressByItemId = [:]
        attempts = []
        sessions = []
        if !keepingSettings {
            settings = PracticeSettings()
        }
        dataPersistence.replaceAll(fresh)
    }
}

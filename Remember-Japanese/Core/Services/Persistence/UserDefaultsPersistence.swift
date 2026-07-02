import Foundation

/// UserDefaults 后端：设置与学习数据分键存储（沿用既有键，用户数据零迁移）。
/// 学习数据以整体 blob 编码，增量接口在内存镜像上修改后整体回写——与抽象前行为完全一致；
/// 真正的增量写入由 SwiftData 后端提供（P10 第二步）。
final class UserDefaultsPersistence: SettingsPersisting, LearningDataPersisting {
    private let settingsKey = "kanaSwipe.settings.v1"
    private let dataKey = "kanaSwipe.learningData.v1"
    private let legacyKey = "kanaSwipe.localLearningStore.v1"
    private let userDefaults: UserDefaults

    /// 内存镜像：增量写接口修改镜像后整体落盘。
    private var cached: LearningSnapshot?

    init(userDefaults: UserDefaults) {
        self.userDefaults = userDefaults
    }

    // MARK: SettingsPersisting

    func loadSettings() -> PracticeSettings? {
        if
            let data = userDefaults.data(forKey: settingsKey),
            let stored = try? JSONDecoder.appDecoder.decode(PracticeSettings.self, from: data)
        {
            return stored
        }
        // 旧合并键里的设置只读取，不在这里清理（清理统一由 load() 的数据迁移完成）。
        return decodeLegacy()?.settings
    }

    func saveSettings(_ settings: PracticeSettings) {
        guard let data = try? JSONEncoder.appEncoder.encode(settings) else { return }
        userDefaults.set(data, forKey: settingsKey)
    }

    // MARK: LearningDataPersisting

    func load() -> LearningSnapshot? {
        if
            let data = userDefaults.data(forKey: dataKey),
            let stored = try? JSONDecoder.appDecoder.decode(PersistedData.self, from: data)
        {
            let snapshot = LearningSnapshot(
                userId: stored.userId,
                progressByItemId: stored.progressByItemId,
                attempts: stored.attempts,
                sessions: stored.sessions
            )
            cached = snapshot
            return snapshot
        }

        // 兼容早期单键存储：迁移数据与设置到分键后清理旧键（与调用顺序无关，设置一并补写）。
        if let legacy = decodeLegacy() {
            let snapshot = LearningSnapshot(
                userId: legacy.userId,
                progressByItemId: legacy.progressByItemId,
                attempts: legacy.attempts,
                sessions: legacy.sessions
            )
            if userDefaults.data(forKey: settingsKey) == nil {
                saveSettings(legacy.settings)
            }
            replaceAll(snapshot)
            userDefaults.removeObject(forKey: legacyKey)
            return snapshot
        }

        return nil
    }

    func replaceAll(_ snapshot: LearningSnapshot) {
        cached = snapshot
        persist(snapshot)
    }

    func appendAttempt(_ attempt: PracticeAttempt) {
        var snapshot = ensureCache()
        snapshot.attempts.append(attempt)
        replaceAll(snapshot)
    }

    func upsertProgress(_ progress: UserItemProgress) {
        var snapshot = ensureCache()
        snapshot.progressByItemId[progress.itemId] = progress
        replaceAll(snapshot)
    }

    func appendSession(_ session: PracticeSession) {
        var snapshot = ensureCache()
        snapshot.sessions.append(session)
        replaceAll(snapshot)
    }

    // MARK: 私有

    private func ensureCache() -> LearningSnapshot {
        cached ?? load() ?? .fresh()
    }

    private func persist(_ snapshot: LearningSnapshot) {
        let data = PersistedData(
            userId: snapshot.userId,
            progressByItemId: snapshot.progressByItemId,
            attempts: snapshot.attempts,
            sessions: snapshot.sessions
        )
        guard let encoded = try? JSONEncoder.appEncoder.encode(data) else { return }
        userDefaults.set(encoded, forKey: dataKey)
    }

    private func decodeLegacy() -> PersistedState? {
        userDefaults.data(forKey: legacyKey)
            .flatMap { try? JSONDecoder.appDecoder.decode(PersistedState.self, from: $0) }
    }
}

/// 分键存储的学习数据格式（键 `kanaSwipe.learningData.v1`）。
private struct PersistedData: Codable {
    let userId: String
    let progressByItemId: [String: UserItemProgress]
    let attempts: [PracticeAttempt]
    let sessions: [PracticeSession]
}

/// 旧版单键存储格式（键 `kanaSwipe.localLearningStore.v1`），仅用于一次性迁移。
private struct PersistedState: Codable {
    let userId: String
    let settings: PracticeSettings
    let progressByItemId: [String: UserItemProgress]
    let attempts: [PracticeAttempt]
    let sessions: [PracticeSession]
}

extension JSONEncoder {
    static var appEncoder: JSONEncoder {
        let encoder = JSONEncoder()
        encoder.dateEncodingStrategy = .iso8601
        return encoder
    }
}

extension JSONDecoder {
    static var appDecoder: JSONDecoder {
        let decoder = JSONDecoder()
        decoder.dateDecodingStrategy = .iso8601
        return decoder
    }
}

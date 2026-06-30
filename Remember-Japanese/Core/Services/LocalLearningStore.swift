import Foundation
import Combine

final class LocalLearningStore: ObservableObject {
    @Published var settings: PracticeSettings {
        didSet { saveSettings() }
    }

    @Published private(set) var userId: String
    @Published private(set) var progressByItemId: [String: UserItemProgress]
    @Published private(set) var attempts: [PracticeAttempt]
    @Published private(set) var sessions: [PracticeSession]

    // 设置与学习数据分键存储：调整设置时只重写很小的设置数据，
    // 不再每次 Stepper 变化都把不断增长的答题记录整体重新编码。
    private let settingsKey = "kanaSwipe.settings.v1"
    private let dataKey = "kanaSwipe.learningData.v1"
    private let legacyKey = "kanaSwipe.localLearningStore.v1"
    private let userDefaults: UserDefaults

    init(userDefaults: UserDefaults = .standard) {
        self.userDefaults = userDefaults

        let decoder = JSONDecoder.appDecoder

        // 兼容早期单键存储：若新键缺失则尝试从旧合并键迁移一次。
        let legacy = userDefaults.data(forKey: legacyKey)
            .flatMap { try? decoder.decode(PersistedState.self, from: $0) }

        if
            let data = userDefaults.data(forKey: settingsKey),
            let storedSettings = try? decoder.decode(PracticeSettings.self, from: data)
        {
            settings = storedSettings
        } else {
            settings = legacy?.settings ?? PracticeSettings()
        }

        if
            let data = userDefaults.data(forKey: dataKey),
            let storedData = try? decoder.decode(PersistedData.self, from: data)
        {
            userId = storedData.userId
            progressByItemId = storedData.progressByItemId
            attempts = storedData.attempts
            sessions = storedData.sessions
        } else if let legacy {
            userId = legacy.userId
            progressByItemId = legacy.progressByItemId
            attempts = legacy.attempts
            sessions = legacy.sessions
        } else {
            userId = UUID().uuidString
            progressByItemId = [:]
            attempts = []
            sessions = []
        }

        // 首次启动或迁移后落盘到新键，并清理旧合并键。
        saveSettings()
        saveData()
        if legacy != nil {
            userDefaults.removeObject(forKey: legacyKey)
        }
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
        saveData()
    }

    func finishSession(_ session: PracticeSession) {
        sessions.append(session)
        saveData()
    }

    func resetLearningData(keepingSettings: Bool = true) {
        userId = UUID().uuidString
        progressByItemId = [:]
        attempts = []
        sessions = []
        if !keepingSettings {
            settings = PracticeSettings()
        }
        saveData()
    }

    private func saveSettings() {
        guard let data = try? JSONEncoder.appEncoder.encode(settings) else { return }
        userDefaults.set(data, forKey: settingsKey)
    }

    private func saveData() {
        let data = PersistedData(
            userId: userId,
            progressByItemId: progressByItemId,
            attempts: attempts,
            sessions: sessions
        )

        guard let encoded = try? JSONEncoder.appEncoder.encode(data) else { return }
        userDefaults.set(encoded, forKey: dataKey)
    }
}

private struct PersistedData: Codable {
    let userId: String
    let progressByItemId: [String: UserItemProgress]
    let attempts: [PracticeAttempt]
    let sessions: [PracticeSession]
}

// 旧版单键存储格式，仅用于一次性迁移。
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

import Foundation

enum LearningItemType: String, Codable, CaseIterable, Hashable {
    case kana
    case vocabulary
    case sentence
    case grammar
    case audio
    case writing
}

struct LearningItem: Identifiable, Codable, Hashable {
    let id: String
    let moduleId: String
    let itemType: LearningItemType
    let displayText: String
    let primaryAnswer: String
    let alternativeAnswers: [String]
    let tags: [String]
    let metadata: [String: String]
    let contentVersion: String

    func hasTag(_ tag: String) -> Bool {
        tags.contains(tag)
    }
}

enum KanaPracticeScope: String, Codable, CaseIterable, Identifiable, Hashable {
    case hiragana
    case katakana
    case mixed

    var id: String { rawValue }

    var title: String {
        switch self {
        case .hiragana:
            return "平假名"
        case .katakana:
            return "片假名"
        case .mixed:
            return "混合"
        }
    }

    var subtitle: String {
        switch self {
        case .hiragana:
            return "先把基础读音记稳"
        case .katakana:
            return "适合补强外来语假名"
        case .mixed:
            return "平片假名一起巩固"
        }
    }
}

/// 假名字符集分组（PDM §5.2 / §12.2）：清音、浊音、半浊音、拗音。
/// 与 `KanaPracticeScope`（平/片/混合）正交，共同决定练习/统计/假名表的内容范围。
enum KanaGroup: String, Codable, CaseIterable, Identifiable, Hashable {
    case seion
    case dakuon
    case handakuon
    case youon

    var id: String { rawValue }

    /// 与内容包 item 的分组 tag 对应。
    var tag: String { rawValue }

    var title: String {
        switch self {
        case .seion: return "清音"
        case .dakuon: return "浊音"
        case .handakuon: return "半浊音"
        case .youon: return "拗音"
        }
    }
}

enum PracticePreset: String, Codable, CaseIterable, Identifiable {
    case light
    case standard
    case intensive

    var id: String { rawValue }

    var title: String {
        switch self {
        case .light:
            return "轻量"
        case .standard:
            return "标准"
        case .intensive:
            return "强化"
        }
    }

    var dailyQuestionTarget: Int {
        switch self {
        case .light:
            return 30
        case .standard:
            return 60
        case .intensive:
            return 100
        }
    }

    var dailyNewCount: Int {
        switch self {
        case .light:
            return 3
        case .standard:
            return 5
        case .intensive:
            return 8
        }
    }
}

enum SessionType: String, Codable, CaseIterable, Identifiable, Hashable {
    case daily
    case free
    case mistake
    case speed
    case confusion

    var id: String { rawValue }

    var title: String {
        switch self {
        case .daily:
            return "今日练习"
        case .free:
            return "自由练习"
        case .mistake:
            return "错题复习"
        case .speed:
            return "极速模式"
        case .confusion:
            return "易混淆专项"
        }
    }
}

struct PracticeSettings: Codable, Hashable {
    var scope: KanaPracticeScope = .hiragana
    var dailyQuestionTarget: Int = PracticePreset.standard.dailyQuestionTarget
    var roundQuestionCount: Int = 20
    var dailyNewCount: Int = PracticePreset.standard.dailyNewCount
    var recycleMistakes: Bool = true
    var hapticsEnabled: Bool = true
    var pauseOnMistake: Bool = false
    var soundEnabled: Bool = false
    /// 划动后用日语语音朗读当前假名读音（PDM §13.3）。
    var speakReadingEnabled: Bool = true
    /// 朗读语速倍率（相对系统默认语速），默认 0.75 倍，范围 0.5–1.25。
    var speechRate: Double = 0.75
    /// 极速模式每题限时（秒），PDM §5.4，范围 2–5，默认 3。
    var speedTimeLimit: Int = 3
    /// 练习/统计的假名字符集范围（PDM §5.2）。默认仅清音，新用户不被浊音/拗音压垮（§18.5）。
    var kanaGroups: Set<KanaGroup> = [.seion]

    mutating func apply(_ preset: PracticePreset) {
        dailyQuestionTarget = preset.dailyQuestionTarget
        dailyNewCount = preset.dailyNewCount
        roundQuestionCount = min(20, preset.dailyQuestionTarget)
    }
}

extension PracticeSettings {
    private enum CodingKeys: String, CodingKey {
        case scope, dailyQuestionTarget, roundQuestionCount, dailyNewCount,
             recycleMistakes, hapticsEnabled, pauseOnMistake, soundEnabled, speakReadingEnabled, speechRate,
             speedTimeLimit, kanaGroups
    }

    // 容错解码：缺失的键回退到默认值，这样新增设置字段不会让旧存档整体重置。
    init(from decoder: Decoder) throws {
        let container = try decoder.container(keyedBy: CodingKeys.self)
        var settings = PracticeSettings()
        // 逐字段 try?：单个字段损坏（类型不符、App 降级后遇到未来枚举值）只回退该字段，
        // 不再让整份设置解码失败而被上层整体重置。
        settings.scope = (try? container.decodeIfPresent(KanaPracticeScope.self, forKey: .scope)) ?? settings.scope
        settings.dailyQuestionTarget = (try? container.decodeIfPresent(Int.self, forKey: .dailyQuestionTarget)) ?? settings.dailyQuestionTarget
        settings.roundQuestionCount = (try? container.decodeIfPresent(Int.self, forKey: .roundQuestionCount)) ?? settings.roundQuestionCount
        settings.dailyNewCount = (try? container.decodeIfPresent(Int.self, forKey: .dailyNewCount)) ?? settings.dailyNewCount
        settings.recycleMistakes = (try? container.decodeIfPresent(Bool.self, forKey: .recycleMistakes)) ?? settings.recycleMistakes
        settings.hapticsEnabled = (try? container.decodeIfPresent(Bool.self, forKey: .hapticsEnabled)) ?? settings.hapticsEnabled
        settings.pauseOnMistake = (try? container.decodeIfPresent(Bool.self, forKey: .pauseOnMistake)) ?? settings.pauseOnMistake
        settings.soundEnabled = (try? container.decodeIfPresent(Bool.self, forKey: .soundEnabled)) ?? settings.soundEnabled
        settings.speakReadingEnabled = (try? container.decodeIfPresent(Bool.self, forKey: .speakReadingEnabled)) ?? settings.speakReadingEnabled
        settings.speechRate = (try? container.decodeIfPresent(Double.self, forKey: .speechRate)) ?? settings.speechRate
        settings.speedTimeLimit = (try? container.decodeIfPresent(Int.self, forKey: .speedTimeLimit)) ?? settings.speedTimeLimit
        let groups = (try? container.decodeIfPresent(Set<KanaGroup>.self, forKey: .kanaGroups)) ?? settings.kanaGroups
        // 至少保留一个分组，避免旧存档或异常数据导致“无题可练”。
        settings.kanaGroups = groups.isEmpty ? [.seion] : groups
        self = settings
    }
}

struct UserItemProgress: Identifiable, Codable, Hashable {
    let id: String
    let userId: String
    let moduleId: String
    let itemId: String
    let itemType: LearningItemType
    var seenCount: Int
    var correctCount: Int
    var wrongCount: Int
    var currentStreak: Int
    var wrongStreak: Int
    var masteryLevel: Int
    var masteryScore: Double
    var easeFactor: Double
    var intervalMinutes: Int
    var averageResponseTimeMs: Int
    var lastSeenAt: Date?
    var lastWrongAt: Date?
    var nextReviewAt: Date?
    var confusionMap: [String: Int]

    var accuracy: Double {
        guard seenCount > 0 else { return 0 }
        return Double(correctCount) / Double(seenCount)
    }

    var isDue: Bool {
        guard let nextReviewAt else { return true }
        return nextReviewAt <= Date()
    }

    /// 唯一的“已掌握”判定来源（PDM §7.3：等级 5 = 已掌握）。
    /// 首页统计、假名表、错题本都应复用它，避免同一假名在不同页面状态不一致。
    var isMastered: Bool { masteryLevel >= 5 }

    var status: MasteryStatus {
        if seenCount == 0 {
            return .new
        }
        // 已掌握优先于易错：即便早期错过，等级达到 5 也视为已掌握（显示为绿色）。
        if isMastered {
            return .mastered
        }
        if wrongCount > 0 && accuracy < 0.75 {
            return .fragile
        }
        return .learning
    }

    static func fresh(userId: String, item: LearningItem) -> UserItemProgress {
        UserItemProgress(
            id: "\(userId)_\(item.moduleId)_\(item.id)",
            userId: userId,
            moduleId: item.moduleId,
            itemId: item.id,
            itemType: item.itemType,
            seenCount: 0,
            correctCount: 0,
            wrongCount: 0,
            currentStreak: 0,
            wrongStreak: 0,
            masteryLevel: 0,
            masteryScore: 0,
            easeFactor: 2.5,
            intervalMinutes: 0,
            averageResponseTimeMs: 0,
            lastSeenAt: nil,
            lastWrongAt: nil,
            nextReviewAt: nil,
            confusionMap: [:]
        )
    }
}

enum MasteryStatus: String, Codable, Hashable {
    case new
    case learning
    case fragile
    case mastered

    var title: String {
        switch self {
        case .new:
            return "未学习"
        case .learning:
            return "学习中"
        case .fragile:
            return "易错"
        case .mastered:
            return "已掌握"
        }
    }

    /// 非颜色状态提示（PDM §13.4 验收）：色弱用户也能通过图形区分掌握状态。
    var systemImage: String {
        switch self {
        case .new:
            return "circle.dashed"
        case .learning:
            return "circle.lefthalf.filled"
        case .fragile:
            return "exclamationmark.triangle.fill"
        case .mastered:
            return "checkmark.seal.fill"
        }
    }
}

struct PracticeAttempt: Identifiable, Codable, Hashable {
    let id: String
    let sessionId: String
    let userId: String
    let moduleId: String
    let itemId: String
    let questionType: QuestionType
    let prompt: String
    let correctAnswer: String
    let selectedAnswer: String
    let selectedDirection: SwipeDirection?
    let correctDirection: SwipeDirection?
    let isCorrect: Bool
    let responseTimeMs: Int
    let createdAt: Date
    let appVersion: String
    let contentVersion: String
}

struct PracticeSession: Identifiable, Codable, Hashable {
    let id: String
    let userId: String
    let moduleId: String
    let sessionType: SessionType
    let startedAt: Date
    var endedAt: Date?
    var totalQuestions: Int
    var correctCount: Int
    var wrongCount: Int
    var averageResponseTimeMs: Int
    var settingsSnapshot: PracticeSettings
}

struct LeveledUpKana: Identifiable, Hashable {
    let id: String
    let prompt: String
    let reading: String
}

struct SessionSummary: Identifiable, Hashable {
    let id: String
    let session: PracticeSession
    let attempts: [PracticeAttempt]
    var leveledUpItemIds: [String] = []

    /// 本轮掌握等级有提升的假名（PDM §9.5 “掌握提升”）。
    var leveledUp: [LeveledUpKana] {
        leveledUpItemIds.compactMap { id in
            guard let attempt = attempts.first(where: { $0.itemId == id }) else { return nil }
            return LeveledUpKana(id: id, prompt: attempt.prompt, reading: attempt.correctAnswer)
        }
    }

    var correctRate: Double {
        guard !attempts.isEmpty else { return 0 }
        let correct = attempts.filter(\.isCorrect).count
        return Double(correct) / Double(attempts.count)
    }

    var duration: TimeInterval {
        guard let endedAt = session.endedAt else { return 0 }
        return endedAt.timeIntervalSince(session.startedAt)
    }

    var averageResponseTimeMs: Int {
        guard !attempts.isEmpty else { return 0 }
        let total = attempts.reduce(0) { $0 + $1.responseTimeMs }
        return total / attempts.count
    }

    var mistakes: [PracticeAttempt] {
        attempts.filter { !$0.isCorrect }
    }

    /// 极速模式超时题：判错且没有滑动方向（PDM §5.4 结果页展示超时题）。
    var timeoutCount: Int {
        attempts.filter { $0.selectedDirection == nil && !$0.isCorrect }.count
    }
}

struct StatsSnapshot: Hashable {
    let todayCompleted: Int
    let todayCorrectRate: Double
    let yesterdayCorrectRate: Double
    let streakDays: Int
    let totalAttempts: Int
    let masteredCount: Int
    let totalItems: Int
    let dueReviewCount: Int
    let mistakeCount: Int
    let averageResponseTimeMs: Int
    let topMistakeItemIds: [String]
}

import Foundation
import SwiftData

// MARK: - SwiftData 记录模型
// 域模型（struct）与存储模型（@Model class）分离：域模型保持 Codable/值语义不动，
// 这里做逐字段映射；枚举存 rawValue，字典/嵌套结构存 JSON Data 列。
// 关键可查询字段（moduleId/itemId/createdAt/isCorrect 等）建为独立列，
// 为 PDM §10.14 的按时间/题型统计维度预留查询能力。

@Model
final class SDUserRecord {
    /// 单用户单行：固定 key 保证唯一。
    @Attribute(.unique) var key: String
    var userId: String

    init(userId: String) {
        self.key = "local"
        self.userId = userId
    }
}

@Model
final class SDAttemptRecord {
    @Attribute(.unique) var id: String
    var sessionId: String
    var userId: String
    var moduleId: String
    var itemId: String
    var questionType: String
    var prompt: String
    var correctAnswer: String
    var selectedAnswer: String
    var selectedDirection: String?
    var correctDirection: String?
    var isCorrect: Bool
    var responseTimeMs: Int
    var createdAt: Date
    var appVersion: String
    var contentVersion: String

    init(_ attempt: PracticeAttempt) {
        id = attempt.id
        sessionId = attempt.sessionId
        userId = attempt.userId
        moduleId = attempt.moduleId
        itemId = attempt.itemId
        questionType = attempt.questionType.rawValue
        prompt = attempt.prompt
        correctAnswer = attempt.correctAnswer
        selectedAnswer = attempt.selectedAnswer
        selectedDirection = attempt.selectedDirection?.rawValue
        correctDirection = attempt.correctDirection?.rawValue
        isCorrect = attempt.isCorrect
        responseTimeMs = attempt.responseTimeMs
        createdAt = attempt.createdAt
        appVersion = attempt.appVersion
        contentVersion = attempt.contentVersion
    }

    var domain: PracticeAttempt {
        PracticeAttempt(
            id: id,
            sessionId: sessionId,
            userId: userId,
            moduleId: moduleId,
            itemId: itemId,
            questionType: QuestionType(rawValue: questionType) ?? .swipeKanaToReading,
            prompt: prompt,
            correctAnswer: correctAnswer,
            selectedAnswer: selectedAnswer,
            selectedDirection: selectedDirection.flatMap(SwipeDirection.init(rawValue:)),
            correctDirection: correctDirection.flatMap(SwipeDirection.init(rawValue:)),
            isCorrect: isCorrect,
            responseTimeMs: responseTimeMs,
            createdAt: createdAt,
            appVersion: appVersion,
            contentVersion: contentVersion
        )
    }
}

@Model
final class SDProgressRecord {
    @Attribute(.unique) var id: String
    var userId: String
    var moduleId: String
    var itemId: String
    var itemType: String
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
    /// [读音: 次数] 混淆表，JSON 编码存储。
    var confusionMapData: Data

    init(_ progress: UserItemProgress) {
        id = progress.id
        userId = progress.userId
        moduleId = progress.moduleId
        itemId = progress.itemId
        itemType = progress.itemType.rawValue
        seenCount = progress.seenCount
        correctCount = progress.correctCount
        wrongCount = progress.wrongCount
        currentStreak = progress.currentStreak
        wrongStreak = progress.wrongStreak
        masteryLevel = progress.masteryLevel
        masteryScore = progress.masteryScore
        easeFactor = progress.easeFactor
        intervalMinutes = progress.intervalMinutes
        averageResponseTimeMs = progress.averageResponseTimeMs
        lastSeenAt = progress.lastSeenAt
        lastWrongAt = progress.lastWrongAt
        nextReviewAt = progress.nextReviewAt
        confusionMapData = (try? JSONEncoder.appEncoder.encode(progress.confusionMap)) ?? Data()
    }

    var domain: UserItemProgress {
        UserItemProgress(
            id: id,
            userId: userId,
            moduleId: moduleId,
            itemId: itemId,
            itemType: LearningItemType(rawValue: itemType) ?? .kana,
            seenCount: seenCount,
            correctCount: correctCount,
            wrongCount: wrongCount,
            currentStreak: currentStreak,
            wrongStreak: wrongStreak,
            masteryLevel: masteryLevel,
            masteryScore: masteryScore,
            easeFactor: easeFactor,
            intervalMinutes: intervalMinutes,
            averageResponseTimeMs: averageResponseTimeMs,
            lastSeenAt: lastSeenAt,
            lastWrongAt: lastWrongAt,
            nextReviewAt: nextReviewAt,
            confusionMap: (try? JSONDecoder.appDecoder.decode([String: Int].self, from: confusionMapData)) ?? [:]
        )
    }
}

@Model
final class SDSessionRecord {
    @Attribute(.unique) var id: String
    var userId: String
    var moduleId: String
    var sessionType: String
    var startedAt: Date
    var endedAt: Date?
    var totalQuestions: Int
    var correctCount: Int
    var wrongCount: Int
    var averageResponseTimeMs: Int
    /// 当时设置快照（PDM §10.8），JSON 编码存储，读取沿用容错解码。
    var settingsData: Data

    // @Model 宏让成员处于 nonisolated 上下文，而 PracticeSettings 的 Codable
    // 一致性按模块默认隔离在 MainActor 上——转换成员显式标回 MainActor
    //（调用方 SwiftDataPersistence 本就在 MainActor，语义不变，仅消除 Swift 6 隐患）。
    @MainActor
    init(_ session: PracticeSession) {
        id = session.id
        userId = session.userId
        moduleId = session.moduleId
        sessionType = session.sessionType.rawValue
        startedAt = session.startedAt
        endedAt = session.endedAt
        totalQuestions = session.totalQuestions
        correctCount = session.correctCount
        wrongCount = session.wrongCount
        averageResponseTimeMs = session.averageResponseTimeMs
        settingsData = (try? JSONEncoder.appEncoder.encode(session.settingsSnapshot)) ?? Data()
    }

    @MainActor
    var domain: PracticeSession {
        PracticeSession(
            id: id,
            userId: userId,
            moduleId: moduleId,
            sessionType: SessionType(rawValue: sessionType) ?? .free,
            startedAt: startedAt,
            endedAt: endedAt,
            totalQuestions: totalQuestions,
            correctCount: correctCount,
            wrongCount: wrongCount,
            averageResponseTimeMs: averageResponseTimeMs,
            settingsSnapshot: (try? JSONDecoder.appDecoder.decode(PracticeSettings.self, from: settingsData)) ?? PracticeSettings()
        )
    }
}

// MARK: - 后端实现

/// SwiftData 学习数据后端（P10-Step2）：逐条真增量写入，
/// 解决 UserDefaults blob 方案下 attempts 增长后“每答一题全量重编码”的体积/内存风险（PDM §11.1 / §26.6）。
final class SwiftDataPersistence: LearningDataPersisting {
    private let container: ModelContainer
    private var context: ModelContext { container.mainContext }

    /// - Parameter inMemoryOnly: 测试用内存容器；生产为磁盘存储（Application Support）。
    init(inMemoryOnly: Bool = false) throws {
        let schema = Schema([SDUserRecord.self, SDAttemptRecord.self, SDProgressRecord.self, SDSessionRecord.self])
        let configuration = ModelConfiguration("KanaSwipeLearningData", schema: schema, isStoredInMemoryOnly: inMemoryOnly)
        container = try ModelContainer(for: schema, configurations: [configuration])
    }

    func load() -> LearningSnapshot? {
        // 无用户行 = 后端为空（首启或等待迁移）。
        guard let user = fetchAll(SDUserRecord.self).first else { return nil }

        let attempts = fetchAll(SDAttemptRecord.self).map(\.domain).sorted { $0.createdAt < $1.createdAt }
        let sessions = fetchAll(SDSessionRecord.self).map(\.domain).sorted { $0.startedAt < $1.startedAt }
        let progressList = fetchAll(SDProgressRecord.self).map(\.domain)

        return LearningSnapshot(
            userId: user.userId,
            progressByItemId: Dictionary(progressList.map { ($0.itemId, $0) }, uniquingKeysWith: { _, latest in latest }),
            attempts: attempts,
            sessions: sessions
        )
    }

    func replaceAll(_ snapshot: LearningSnapshot) {
        try? context.delete(model: SDUserRecord.self)
        try? context.delete(model: SDAttemptRecord.self)
        try? context.delete(model: SDProgressRecord.self)
        try? context.delete(model: SDSessionRecord.self)

        context.insert(SDUserRecord(userId: snapshot.userId))
        snapshot.attempts.forEach { context.insert(SDAttemptRecord($0)) }
        snapshot.progressByItemId.values.forEach { context.insert(SDProgressRecord($0)) }
        snapshot.sessions.forEach { context.insert(SDSessionRecord($0)) }
        save()
    }

    func appendAttempt(_ attempt: PracticeAttempt) {
        context.insert(SDAttemptRecord(attempt))
        save()
    }

    func upsertProgress(_ progress: UserItemProgress) {
        // 先删同 id 旧记录再插入：语义明确的 upsert。
        let progressId = progress.id
        try? context.delete(model: SDProgressRecord.self, where: #Predicate { $0.id == progressId })
        context.insert(SDProgressRecord(progress))
        save()
    }

    func appendSession(_ session: PracticeSession) {
        context.insert(SDSessionRecord(session))
        save()
    }

    private func fetchAll<T: PersistentModel>(_ type: T.Type) -> [T] {
        (try? context.fetch(FetchDescriptor<T>())) ?? []
    }

    private func save() {
        try? context.save()
    }
}

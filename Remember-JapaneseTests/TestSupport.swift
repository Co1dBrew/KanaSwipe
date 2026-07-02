import Foundation
@testable import Remember_Japanese

/// 测试工厂：集中构造核心模型，避免每个测试重复填 18 个字段。
enum Fixture {
    static func progress(
        itemId: String,
        moduleId: String = "kana_basic",
        seenCount: Int = 0,
        correctCount: Int = 0,
        wrongCount: Int = 0,
        currentStreak: Int = 0,
        wrongStreak: Int = 0,
        masteryLevel: Int = 0,
        masteryScore: Double = 0,
        averageResponseTimeMs: Int = 0,
        lastWrongAt: Date? = nil,
        nextReviewAt: Date? = nil,
        confusionMap: [String: Int] = [:]
    ) -> UserItemProgress {
        UserItemProgress(
            id: "u_\(moduleId)_\(itemId)",
            userId: "u",
            moduleId: moduleId,
            itemId: itemId,
            itemType: .kana,
            seenCount: seenCount,
            correctCount: correctCount,
            wrongCount: wrongCount,
            currentStreak: currentStreak,
            wrongStreak: wrongStreak,
            masteryLevel: masteryLevel,
            masteryScore: masteryScore,
            easeFactor: 2.5,
            intervalMinutes: 0,
            averageResponseTimeMs: averageResponseTimeMs,
            lastSeenAt: nil,
            lastWrongAt: lastWrongAt,
            nextReviewAt: nextReviewAt,
            confusionMap: confusionMap
        )
    }

    static func attempt(
        itemId: String,
        moduleId: String = "kana_basic",
        isCorrect: Bool,
        responseTimeMs: Int = 1_000,
        createdAt: Date
    ) -> PracticeAttempt {
        PracticeAttempt(
            id: UUID().uuidString,
            sessionId: "s",
            userId: "u",
            moduleId: moduleId,
            itemId: itemId,
            questionType: .swipeKanaToReading,
            prompt: itemId,
            correctAnswer: "a",
            selectedAnswer: isCorrect ? "a" : "ka",
            selectedDirection: .up,
            correctDirection: .up,
            isCorrect: isCorrect,
            responseTimeMs: responseTimeMs,
            createdAt: createdAt,
            appVersion: "test",
            contentVersion: "kana_basic_1.0.0"
        )
    }

    static func result(
        isCorrect: Bool,
        correctAnswer: String = "a",
        selectedAnswer: String,
        responseTimeMs: Int
    ) -> EvaluationResult {
        EvaluationResult(
            isCorrect: isCorrect,
            correctAnswer: correctAnswer,
            selectedAnswer: selectedAnswer,
            selectedDirection: isCorrect ? .up : .down,
            correctDirection: .up,
            responseTimeMs: responseTimeMs
        )
    }

    /// 每个 store 用独立的 UserDefaults suite，测试之间互不污染。
    static func inMemoryStore() -> LocalLearningStore {
        let suite = "kanaswipe.tests.\(UUID().uuidString)"
        let defaults = UserDefaults(suiteName: suite)!
        defaults.removePersistentDomain(forName: suite)
        return LocalLearningStore(userDefaults: defaults)
    }

    /// 固定时间点，避免依赖 wall clock。
    static func date(_ iso: String) -> Date {
        ISO8601DateFormatter().date(from: iso) ?? Date(timeIntervalSince1970: 0)
    }
}

/// 不排入任何队列的调度器：测试用 continueAfterFeedback() 手动推进，
/// 避免练习页的自动进入计时器在测试进程中悬挂（导致 xcodebuild test 卡住）。
struct ManualDelayScheduler: DelayedActionScheduling {
    @discardableResult
    func schedule(after seconds: TimeInterval, _ action: @escaping () -> Void) -> DispatchWorkItem {
        DispatchWorkItem(block: action)
    }
}

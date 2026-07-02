import SwiftUI
import Combine

@MainActor
final class PracticeViewModel: ObservableObject {
    @Published private(set) var session: PracticeSession
    @Published private(set) var questions: [PracticeQuestion]
    @Published private(set) var currentIndex: Int = 0
    @Published private(set) var feedback: PracticeFeedback?
    @Published private(set) var summary: SessionSummary?
    @Published private(set) var isLocked = false

    private let module: any LearningModule
    private let store: LocalLearningStore
    private let engine: PracticeEngine
    private let advanceScheduler: DelayedActionScheduling
    private var questionStartedAt: Date
    private var sessionAttempts: [PracticeAttempt] = []
    private var targetQuestionCount: Int
    /// 进度条/题号显示用的稳定分母：等于本轮宣告的题量。
    /// 错题回收插入的题目算作“附加题”，不应让进度条回退（PDM §9.4）。
    private var announcedTotal: Int
    private var leveledUpItemIds: [String] = []
    /// 自动进入下一题的延时任务，手动“继续”时需要取消它，避免一次跳两题。
    private var pendingAdvance: DispatchWorkItem?

    /// scheduler / dateProvider 可注入，便于单元测试与复习算法 A/B（PDM §10.13 / 验收 D4）。
    /// 生产调用继续使用默认值（nil），行为不变。
    /// 用 `nil + ??` 而不是直接默认值：默认参数表达式会在调用方上下文求值，
    /// 而 `StateObject(wrappedValue:)` 的 autoclosure 是 nonisolated 的，
    /// 直接构造 MainActor 隔离的默认值会产生 Swift 6 并发警告；移入 init 体内则在 MainActor 上求值。
    init(
        module: any LearningModule,
        store: LocalLearningStore,
        sessionType: SessionType,
        scheduler: ReviewScheduler? = nil,
        dateProvider: DateProviding? = nil,
        advanceScheduler: DelayedActionScheduling? = nil
    ) {
        self.module = module
        self.store = store
        self.engine = PracticeEngine(
            module: module,
            scheduler: scheduler ?? SimpleReviewScheduler(),
            dateProvider: dateProvider ?? SystemDateProvider()
        )
        self.advanceScheduler = advanceScheduler ?? MainQueueDelayScheduler()

        let startedAt = Date()
        let targetCount = Self.targetCount(for: sessionType, store: store, module: module)
        self.targetQuestionCount = targetCount
        self.announcedTotal = targetCount

        self.session = PracticeSession(
            id: UUID().uuidString,
            userId: store.userId,
            moduleId: module.id,
            sessionType: sessionType,
            startedAt: startedAt,
            endedAt: nil,
            totalQuestions: targetCount,
            correctCount: 0,
            wrongCount: 0,
            averageResponseTimeMs: 0,
            settingsSnapshot: store.settings
        )

        self.questions = engine.createQuestions(
            store: store,
            sessionType: sessionType,
            targetCount: targetCount
        )
        self.questionStartedAt = startedAt
    }

    var currentQuestion: PracticeQuestion? {
        guard questions.indices.contains(currentIndex) else { return nil }
        return questions[currentIndex]
    }

    /// 本轮总量 = 宣告题量 + 已插入的错题回收附加题（R20 用户反馈：回收题完全计入，不删除）。
    var totalCount: Int { questions.count }

    /// 剩余题数（含当前正在作答的一题）；答错插入回收题时即时 +1，如实反映还要练多少。
    var remainingCount: Int { max(questions.count - currentIndex, 0) }

    var progressValue: Double {
        guard totalCount > 0 else { return 0 }
        return min(Double(currentIndex) / Double(totalCount), 1)
    }

    var progressText: String {
        "剩余 \(remainingCount) 题"
    }

    /// 极速模式（PDM §5.4）：每题限时、答错不长暂停、不做错题回收。
    var isSpeedMode: Bool { session.sessionType == .speed }
    var speedTimeLimit: Int { max(store.settings.speedTimeLimit, 1) }

    func submit(direction: SwipeDirection) {
        guard !isLocked, let question = currentQuestion else { return }
        guard let selectedOption = question.option(for: direction) else { return }

        isLocked = true
        let responseTimeMs = max(Int(Date().timeIntervalSince(questionStartedAt) * 1_000), 1)
        let answer = UserAnswer(
            selectedAnswerId: selectedOption.id,
            selectedAnswer: selectedOption.value,
            selectedDirection: direction,
            responseTimeMs: responseTimeMs
        )
        let result = record(question: question, answer: answer)
        presentFeedback(promptValue: question.prompt.value, result: result, timedOut: false)
    }

    /// 极速模式限时到点：判为答错（无方向），并快速进入下一题。
    func submitTimeout() {
        guard isSpeedMode, !isLocked, let question = currentQuestion else { return }

        isLocked = true
        let answer = UserAnswer(
            selectedAnswerId: nil,
            selectedAnswer: "",
            selectedDirection: nil,
            responseTimeMs: speedTimeLimit * 1_000
        )
        let result = record(question: question, answer: answer)
        presentFeedback(promptValue: question.prompt.value, result: result, timedOut: true)
    }

    /// 评估答案、落库、更新掌握度、记录升级与（非极速模式下的）错题回收。
    private func record(question: PracticeQuestion, answer: UserAnswer) -> EvaluationResult {
        let result = engine.evaluate(question: question, answer: answer)
        let item = module.item(withId: question.itemId)
        let currentProgress = item.map { store.progress(for: $0) }
        let updatedProgress = currentProgress.map {
            engine.updateProgress(current: $0, result: result, store: store)
        }

        if let item, let currentProgress, let updatedProgress {
            let attempt = engine.makeAttempt(
                sessionId: session.id,
                userId: store.userId,
                question: question,
                result: result,
                contentVersion: item.contentVersion
            )
            sessionAttempts.append(attempt)
            store.recordAttempt(attempt, progress: updatedProgress)
            if updatedProgress.masteryLevel > currentProgress.masteryLevel,
               !leveledUpItemIds.contains(item.id) {
                leveledUpItemIds.append(item.id)
            }
            // 极速模式保持固定快节奏，错题只在结束页展示，不插入回收题（PDM §5.4）。
            if !isSpeedMode {
                scheduleRecycleIfNeeded(question: question, item: item, progress: updatedProgress, result: result)
            }
        }

        return result
    }

    private func presentFeedback(promptValue: String, result: EvaluationResult, timedOut: Bool) {
        HapticsManager.play(isCorrect: result.isCorrect, enabled: store.settings.hapticsEnabled)
        SoundManager.play(isCorrect: result.isCorrect, enabled: store.settings.soundEnabled)
        // 无论对错，朗读当前假名的正确读音（语速可在设置中调整）。
        SpeechManager.shared.speak(
            promptValue,
            enabled: store.settings.speakReadingEnabled,
            rateMultiplier: store.settings.speechRate
        )

        let title: String
        if result.isCorrect {
            title = "正确"
        } else if timedOut {
            title = "超时"
        } else {
            title = "再看一眼"
        }

        feedback = PracticeFeedback(
            isCorrect: result.isCorrect,
            title: title,
            detail: result.isCorrect ? "读音 \(result.correctAnswer)" : "正确答案：\(result.correctAnswer)",
            selectedDirection: result.selectedDirection,
            correctDirection: result.correctDirection
        )

        // 普通模式支持“错误后暂停查看”；极速模式忽略该设置，保持快节奏。
        if !result.isCorrect && store.settings.pauseOnMistake && !isSpeedMode {
            return
        }

        let delay: Double
        if isSpeedMode {
            delay = result.isCorrect ? 0.15 : 0.5
        } else {
            delay = result.isCorrect ? 0.32 : 0.9
        }
        pendingAdvance = advanceScheduler.schedule(after: delay) { [weak self] in self?.advance() }
    }

    func continueAfterFeedback() {
        guard isLocked else { return }
        advance()
    }

    /// 本轮是否已有作答——决定退出时是显示总结还是直接返回（用户反馈 R19）。
    var hasAnsweredThisSession: Bool {
        !sessionAttempts.isEmpty
    }

    /// 中途退出：已作答就立即结算并显示总结，不丢弃本次学习记录（用户反馈 R19）。
    func finishEarly() {
        guard summary == nil, hasAnsweredThisSession else { return }
        pendingAdvance?.cancel()
        pendingAdvance = nil
        feedback = nil
        finish()
    }

    func restart(as sessionType: SessionType? = nil) {
        let newType = sessionType ?? session.sessionType
        pendingAdvance?.cancel()
        pendingAdvance = nil
        currentIndex = 0
        feedback = nil
        summary = nil
        isLocked = false
        sessionAttempts = []
        leveledUpItemIds = []

        let startedAt = Date()
        targetQuestionCount = Self.targetCount(for: newType, store: store, module: module)
        announcedTotal = targetQuestionCount
        session = PracticeSession(
            id: UUID().uuidString,
            userId: store.userId,
            moduleId: module.id,
            sessionType: newType,
            startedAt: startedAt,
            endedAt: nil,
            totalQuestions: targetQuestionCount,
            correctCount: 0,
            wrongCount: 0,
            averageResponseTimeMs: 0,
            settingsSnapshot: store.settings
        )
        questions = engine.createQuestions(store: store, sessionType: newType, targetCount: targetQuestionCount)
        questionStartedAt = startedAt
    }

    private func advance() {
        // 取消任何仍在排队的自动进入，避免手动“继续”后定时器再触发一次导致跳题。
        pendingAdvance?.cancel()
        pendingAdvance = nil

        feedback = nil
        currentIndex += 1

        // 答完全部题目（宣告题量 + 回收附加题）才结算：错题回收一道不删（R20 用户反馈）。
        if currentIndex >= questions.count {
            finish()
        } else {
            questionStartedAt = Date()
            isLocked = false
        }
    }

    private func finish() {
        let correctCount = sessionAttempts.filter(\.isCorrect).count
        let wrongCount = sessionAttempts.count - correctCount
        let averageResponse = sessionAttempts.isEmpty
            ? 0
            : sessionAttempts.reduce(0) { $0 + $1.responseTimeMs } / sessionAttempts.count

        session.endedAt = Date()
        session.totalQuestions = sessionAttempts.count
        session.correctCount = correctCount
        session.wrongCount = wrongCount
        session.averageResponseTimeMs = averageResponse

        store.finishSession(session)
        summary = SessionSummary(
            id: session.id,
            session: session,
            attempts: sessionAttempts,
            leveledUpItemIds: leveledUpItemIds
        )
        isLocked = false
    }

    private func scheduleRecycleIfNeeded(
        question: PracticeQuestion,
        item: LearningItem,
        progress: UserItemProgress,
        result: EvaluationResult
    ) {
        guard store.settings.recycleMistakes, !result.isCorrect else { return }
        // 限制单轮回收题上限，避免连续答错时本轮无限增长（不丢弃已排定的题目）。
        guard questions.count < announcedTotal + 12 else { return }

        let recycleQuestion = module.makeRecycleQuestion(
            for: item,
            progress: progress,
            avoiding: question.correctDirection,
            settings: store.settings
        )
        let insertIndex = min(currentIndex + Int.random(in: 4...6), questions.count)
        questions.insert(recycleQuestion, at: insertIndex)
    }

    private static func targetCount(
        for sessionType: SessionType,
        store: LocalLearningStore,
        module: any LearningModule
    ) -> Int {
        let roundCount = max(store.settings.roundQuestionCount, 1)

        guard sessionType == .daily else {
            return roundCount
        }

        let stats = StatsService.snapshot(store: store, items: module.loadItems(), moduleId: module.id)
        let remaining = max(store.settings.dailyQuestionTarget - stats.todayCompleted, 1)
        return min(roundCount, remaining)
    }
}

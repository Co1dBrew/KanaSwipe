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
    private var questionStartedAt: Date
    private var sessionAttempts: [PracticeAttempt] = []
    private var targetQuestionCount: Int
    /// 进度条/题号显示用的稳定分母：等于本轮宣告的题量。
    /// 错题回收插入的题目算作“附加题”，不应让进度条回退（PDM §9.4）。
    private var announcedTotal: Int
    private var leveledUpItemIds: [String] = []
    /// 自动进入下一题的延时任务，手动“继续”时需要取消它，避免一次跳两题。
    private var pendingAdvance: DispatchWorkItem?

    init(module: any LearningModule, store: LocalLearningStore, sessionType: SessionType) {
        self.module = module
        self.store = store
        self.engine = PracticeEngine(module: module)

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

    var progressValue: Double {
        guard announcedTotal > 0 else { return 0 }
        return min(Double(currentIndex) / Double(announcedTotal), 1)
    }

    var progressText: String {
        guard announcedTotal > 0 else { return "0 / 0" }
        return "\(min(currentIndex + 1, announcedTotal)) / \(announcedTotal)"
    }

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
            scheduleRecycleIfNeeded(question: question, item: item, progress: updatedProgress, result: result)
        }

        HapticsManager.play(isCorrect: result.isCorrect, enabled: store.settings.hapticsEnabled)
        // 无论对错，朗读当前假名的正确读音（语速可在设置中调整）。
        SpeechManager.shared.speak(
            question.prompt.value,
            enabled: store.settings.speakReadingEnabled,
            rateMultiplier: store.settings.speechRate
        )

        feedback = PracticeFeedback(
            isCorrect: result.isCorrect,
            title: result.isCorrect ? "正确" : "再看一眼",
            detail: result.isCorrect ? "读音 \(result.correctAnswer)" : "正确答案：\(result.correctAnswer)",
            selectedDirection: result.selectedDirection,
            correctDirection: result.correctDirection
        )

        if !result.isCorrect && store.settings.pauseOnMistake {
            return
        }

        let delay = result.isCorrect ? 0.32 : 0.9
        let work = DispatchWorkItem { [weak self] in self?.advance() }
        pendingAdvance = work
        DispatchQueue.main.asyncAfter(deadline: .now() + delay, execute: work)
    }

    func continueAfterFeedback() {
        guard isLocked else { return }
        advance()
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

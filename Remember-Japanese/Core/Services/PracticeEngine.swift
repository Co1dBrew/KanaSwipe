import Foundation

struct PracticeEngine {
    let module: LearningModule
    let scheduler: ReviewScheduler
    let dateProvider: DateProviding

    init(
        module: LearningModule,
        scheduler: ReviewScheduler = SimpleReviewScheduler(),
        dateProvider: DateProviding = SystemDateProvider()
    ) {
        self.module = module
        self.scheduler = scheduler
        self.dateProvider = dateProvider
    }

    func createQuestions(
        store: LocalLearningStore,
        sessionType: SessionType,
        targetCount: Int
    ) -> [PracticeQuestion] {
        let context = PracticeContext(
            userId: store.userId,
            sessionType: sessionType,
            settings: store.settings,
            targetCount: targetCount,
            now: dateProvider.now,
            progressByItemId: Dictionary(
                uniqueKeysWithValues: store.progress(moduleId: module.id).map { ($0.itemId, $0) }
            )
        )

        return module.generateQuestions(context: context)
    }

    func evaluate(question: PracticeQuestion, answer: UserAnswer) -> EvaluationResult {
        module.evaluate(question: question, answer: answer)
    }

    func makeAttempt(
        sessionId: String,
        userId: String,
        question: PracticeQuestion,
        result: EvaluationResult,
        contentVersion: String
    ) -> PracticeAttempt {
        PracticeAttempt(
            id: UUID().uuidString,
            sessionId: sessionId,
            userId: userId,
            moduleId: question.moduleId,
            itemId: question.itemId,
            questionType: question.questionType,
            prompt: question.prompt.value,
            correctAnswer: result.correctAnswer,
            selectedAnswer: result.selectedAnswer,
            selectedDirection: result.selectedDirection,
            correctDirection: result.correctDirection,
            isCorrect: result.isCorrect,
            responseTimeMs: result.responseTimeMs,
            createdAt: dateProvider.now,
            appVersion: Bundle.main.infoDictionary?["CFBundleShortVersionString"] as? String ?? "1.0",
            contentVersion: contentVersion
        )
    }

    func updateProgress(
        current progress: UserItemProgress,
        result: EvaluationResult,
        store: LocalLearningStore
    ) -> UserItemProgress {
        scheduler.nextReview(
            progress: progress,
            result: result,
            context: ReviewContext(now: dateProvider.now, userId: store.userId, moduleId: module.id)
        ).progress
    }
}

import Foundation

protocol ContentProviding {
    func loadItems() -> [LearningItem]
}

protocol AnswerEvaluating {
    func evaluate(question: PracticeQuestion, answer: UserAnswer) -> EvaluationResult
}

protocol QuestionGenerating {
    func generateQuestions(context: PracticeContext) -> [PracticeQuestion]
}

protocol LearningModule: ContentProviding, QuestionGenerating, AnswerEvaluating {
    var id: String { get }
    var name: String { get }
    var version: String { get }
    var supportedQuestionTypes: [QuestionType] { get }

    /// 按 ID 取回内容项，供答题记录、错题回收等流程使用（不再依赖具体模块类型）。
    func item(withId id: String) -> LearningItem?

    /// 为错题回收单独生成一道题，方向尽量避开刚才答对的方向。
    /// 题型/干扰项策略由模块自行决定，练习层无需了解 kana 细节（PDM §18.4 / D2、D3）。
    func makeRecycleQuestion(
        for item: LearningItem,
        progress: UserItemProgress?,
        avoiding direction: SwipeDirection?,
        settings: PracticeSettings
    ) -> PracticeQuestion
}

struct PracticeContext {
    let userId: String
    let sessionType: SessionType
    let settings: PracticeSettings
    let targetCount: Int
    let now: Date
    let progressByItemId: [String: UserItemProgress]
}

struct ReviewContext {
    let now: Date
    let userId: String
    let moduleId: String
}

struct ReviewUpdate {
    let progress: UserItemProgress
}

protocol ReviewScheduler {
    func nextReview(
        progress: UserItemProgress,
        result: EvaluationResult,
        context: ReviewContext
    ) -> ReviewUpdate
}

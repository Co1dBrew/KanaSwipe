import XCTest
@testable import Remember_Japanese

/// 覆盖 PDM §9.4 进度分母稳定、§7.4 错题回收、§9.5 掌握提升记录。
/// 关闭音效/触感/朗读，避免在测试进程里触碰 AVAudioSession / Haptics。
@MainActor
final class PracticeViewModelTests: XCTestCase {
    private func makeStore(round: Int = 20) -> LocalLearningStore {
        let store = Fixture.inMemoryStore()
        store.settings.scope = .hiragana
        store.settings.roundQuestionCount = round
        store.settings.recycleMistakes = true
        store.settings.speakReadingEnabled = false
        store.settings.hapticsEnabled = false
        store.settings.pauseOnMistake = false
        return store
    }

    private func wrongDirection(for question: PracticeQuestion) -> SwipeDirection {
        SwipeDirection.allCases.first { $0 != question.correctDirection } ?? .down
    }

    /// 注入不悬挂真实计时器的调度器，测试完全确定性。
    private func makeViewModel(store: LocalLearningStore, sessionType: SessionType = .free) -> PracticeViewModel {
        PracticeViewModel(
            module: KanaBasicModule(),
            store: store,
            sessionType: sessionType,
            advanceScheduler: ManualDelayScheduler()
        )
    }

    func test_givenFreeSession_whenStarted_thenRemainingShowsRoundCount() {
        let vm = makeViewModel(store: makeStore(round: 20))

        XCTAssertEqual(vm.progressText, "剩余 20 题")
        XCTAssertEqual(vm.questions.count, 20)
        XCTAssertEqual(vm.remainingCount, 20)
    }

    func test_givenWrongAnswer_whenRecycled_thenRemainingCountReflectsInsertion() {
        let vm = makeViewModel(store: makeStore(round: 20))
        let question = vm.currentQuestion!
        let before = vm.questions.count

        vm.submit(direction: wrongDirection(for: question))

        // R20 用户反馈：回收附加题完全计入剩余数量，让用户看到还要练多少。
        XCTAssertEqual(vm.questions.count, before + 1, "答错应插入一道回收题")
        XCTAssertEqual(vm.remainingCount, 21, "剩余数立即反映回收插入")

        vm.continueAfterFeedback()
        XCTAssertEqual(vm.remainingCount, 20, "进入下一题后剩余 = 21 - 已完成 1")
        XCTAssertEqual(vm.progressText, "剩余 20 题")
    }

    func test_givenCorrectAnswer_whenSubmitted_thenNoRecycleInserted() {
        let vm = makeViewModel(store: makeStore(round: 20))
        let question = vm.currentQuestion!
        let before = vm.questions.count

        vm.submit(direction: question.correctDirection!)

        XCTAssertEqual(vm.questions.count, before, "答对不触发回收")
    }

    func test_givenSingleQuestionSession_whenFastCorrect_thenSummaryRecordsLevelUp() {
        let vm = makeViewModel(store: makeStore(round: 1))
        let question = vm.currentQuestion!

        vm.submit(direction: question.correctDirection!)
        vm.continueAfterFeedback() // 同步推进，取消挂起的自动进入

        let summary = try! XCTUnwrap(vm.summary)
        XCTAssertEqual(summary.attempts.count, 1)
        XCTAssertFalse(summary.leveledUp.isEmpty, "首次快速答对应记录掌握提升")
    }

    func test_givenRecycleDisabled_whenWrongAnswer_thenNoRecycleInserted() {
        let store = makeStore(round: 20)
        store.settings.recycleMistakes = false
        let vm = makeViewModel(store: store)
        let question = vm.currentQuestion!
        let before = vm.questions.count

        vm.submit(direction: wrongDirection(for: question))

        XCTAssertEqual(vm.questions.count, before, "关闭错题回收后答错不插入附加题")
    }

    // MARK: 极速模式（PDM §5.4）

    func test_givenSpeedSession_whenStarted_thenIsSpeedModeAndUsesRoundCount() {
        let vm = makeViewModel(store: makeStore(round: 20), sessionType: .speed)

        XCTAssertTrue(vm.isSpeedMode)
        XCTAssertEqual(vm.questions.count, 20, "极速模式用每轮题数作为题量")
    }

    func test_givenSingleQuestionSpeed_whenTimeout_thenSummaryCountsTimeoutAsMistake() {
        let vm = makeViewModel(store: makeStore(round: 1), sessionType: .speed)

        vm.submitTimeout()
        vm.continueAfterFeedback()

        let summary = try! XCTUnwrap(vm.summary)
        XCTAssertEqual(summary.attempts.count, 1)
        XCTAssertEqual(summary.mistakes.count, 1, "超时判错")
        XCTAssertEqual(summary.timeoutCount, 1)
        XCTAssertNil(summary.attempts.first?.selectedDirection, "超时题没有滑动方向")
    }

    func test_givenSpeedSession_whenWrongAnswer_thenNoRecycleEvenIfEnabled() {
        let store = makeStore(round: 20)
        store.settings.recycleMistakes = true
        let vm = makeViewModel(store: store, sessionType: .speed)
        let question = vm.currentQuestion!

        vm.submit(direction: wrongDirection(for: question))

        XCTAssertEqual(vm.questions.count, 20, "极速模式即使开启回收也不插入附加题")
    }

    func test_givenNonSpeedSession_whenSubmitTimeout_thenIgnored() {
        let vm = makeViewModel(store: makeStore(round: 20), sessionType: .free)
        let before = vm.currentIndex

        vm.submitTimeout()

        XCTAssertEqual(vm.currentIndex, before, "非极速模式忽略超时提交")
        XCTAssertFalse(vm.isLocked)
    }

    // MARK: 每日题量 + 错题回收全量练完（用户反馈 R20：回收题不删、剩余数如实显示）

    func test_givenDailySessionWithRecycles_whenAllAnswered_thenRecycledQuestionsNotDropped() {
        let store = makeStore(round: 20)
        store.settings.dailyQuestionTarget = 3
        let vm = makeViewModel(store: store, sessionType: .daily)
        XCTAssertEqual(vm.questions.count, 3, "宣告题量 = min(每轮, 剩余目标)")

        // 前 3 题全答错：各插入一道回收附加题（本轮总量 3 + 3 = 6）。
        for _ in 0..<3 {
            vm.submit(direction: wrongDirection(for: vm.currentQuestion!))
            vm.continueAfterFeedback()
        }
        XCTAssertEqual(vm.questions.count, 6, "3 道错题各回收一次")
        XCTAssertNil(vm.summary, "回收附加题必须练完，不得在宣告题量处截断")
        XCTAssertEqual(vm.remainingCount, 3, "剩余数如实显示回收附加题")

        // 回收题全部答对（不再产生新插入）→ 答完全部 6 题才结算。
        for _ in 0..<3 {
            vm.submit(direction: vm.currentQuestion!.correctDirection!)
            vm.continueAfterFeedback()
        }

        let summary = try! XCTUnwrap(vm.summary)
        XCTAssertEqual(summary.attempts.count, 6, "每日练习 + 今日错题回收全部计入本轮")
    }

    func test_givenPriorTodayAttempts_whenDailySessionStarts_thenAnnouncedCountShrinksToRemaining() {
        let store = makeStore(round: 20)
        store.settings.dailyQuestionTarget = 3
        // 今天已完成 2 题（上一轮），本轮宣告题量收缩为剩余的 1 题。
        store.recordAttempt(Fixture.attempt(itemId: "hiragana_a", isCorrect: true, createdAt: Date()),
                            progress: Fixture.progress(itemId: "hiragana_a"))
        store.recordAttempt(Fixture.attempt(itemId: "hiragana_i", isCorrect: true, createdAt: Date()),
                            progress: Fixture.progress(itemId: "hiragana_i"))

        let vm = makeViewModel(store: store, sessionType: .daily)
        XCTAssertEqual(vm.questions.count, 1, "跨轮累计：宣告题量 = 每日题量 - 今日已完成")

        vm.submit(direction: vm.currentQuestion!.correctDirection!)
        vm.continueAfterFeedback()

        XCTAssertNotNil(vm.summary, "答完剩余题量即结算")
        XCTAssertEqual(vm.summary?.attempts.count, 1)
    }

    func test_givenFreeSession_whenDailyTargetTiny_thenNotAffected() {
        let store = makeStore(round: 20)
        store.settings.dailyQuestionTarget = 1
        let vm = makeViewModel(store: store, sessionType: .free)

        vm.submit(direction: vm.currentQuestion!.correctDirection!)
        vm.continueAfterFeedback()

        XCTAssertNil(vm.summary, "每日题量只约束今日练习，不影响自由练习")
        XCTAssertEqual(vm.currentIndex, 1)
    }

    func test_givenAnsweredHalf_whenFinishEarly_thenSummaryShowsPartialAttempts() {
        let store = makeStore(round: 20)
        let vm = makeViewModel(store: store)

        vm.submit(direction: vm.currentQuestion!.correctDirection!)
        vm.continueAfterFeedback()
        vm.submit(direction: wrongDirection(for: vm.currentQuestion!))
        vm.finishEarly() // 反馈展示中退出也应立即结算

        let summary = try! XCTUnwrap(vm.summary)
        XCTAssertEqual(summary.attempts.count, 2, "中途退出保留已作答记录")
        XCTAssertEqual(summary.mistakes.count, 1)
        XCTAssertNotNil(summary.session.endedAt)
    }

    func test_givenNoAnswers_whenFinishEarly_thenNoSummary() {
        let vm = makeViewModel(store: makeStore(round: 20))

        vm.finishEarly()

        XCTAssertNil(vm.summary, "未作答直接返回，不生成空总结")
        XCTAssertFalse(vm.hasAnsweredThisSession)
    }

    // MARK: 状态机竞态序列（R10 审计）

    func test_givenAnswered_whenSubmitAgainSameQuestion_thenSecondSubmitIgnored() {
        let store = makeStore(round: 20)
        let vm = makeViewModel(store: store)
        let question = vm.currentQuestion!

        vm.submit(direction: question.correctDirection!)
        vm.submit(direction: wrongDirection(for: question))

        XCTAssertTrue(vm.isLocked)
        XCTAssertEqual(vm.currentIndex, 0, "反馈期间不前进")
        XCTAssertEqual(store.attempts.count, 1, "同一题不能提交两次")
    }

    func test_givenAnsweredInSpeedMode_whenTimeoutFiresLate_thenTimeoutIgnored() {
        let store = makeStore(round: 20)
        let vm = makeViewModel(store: store, sessionType: .speed)
        let question = vm.currentQuestion!

        vm.submit(direction: question.correctDirection!)
        vm.submitTimeout() // 模拟计时任务在用户作答后才醒来

        XCTAssertEqual(store.attempts.count, 1, "超时不得在作答后再记一次")
    }

    func test_givenFeedbackDismissed_whenContinueCalledTwice_thenAdvancesExactlyOnce() {
        let vm = makeViewModel(store: makeStore(round: 20))
        let question = vm.currentQuestion!

        vm.submit(direction: wrongDirection(for: question))
        vm.continueAfterFeedback()
        let indexAfterFirst = vm.currentIndex
        vm.continueAfterFeedback() // 未答题时的重复“继续”应被忽略

        XCTAssertEqual(indexAfterFirst, 1)
        XCTAssertEqual(vm.currentIndex, 1, "重复继续不得跳题")
        XCTAssertFalse(vm.isLocked)
    }

    func test_givenSpeedTimeout_whenProgressSaved_thenNoEmptyConfusionKey() {
        let store = makeStore(round: 1)
        let vm = makeViewModel(store: store, sessionType: .speed)
        let itemId = vm.currentQuestion!.itemId

        vm.submitTimeout()
        vm.continueAfterFeedback()

        let progress = store.progress(moduleId: "kana_basic").first { $0.itemId == itemId }
        XCTAssertEqual(progress?.wrongCount, 1)
        XCTAssertEqual(progress?.confusionMap.keys.contains(""), false, "超时不得污染混淆表")
    }
}

import SwiftUI

struct PracticeView: View {
    @Environment(\.dismiss) private var dismiss
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @Environment(\.scenePhase) private var scenePhase
    @Environment(\.verticalSizeClass) private var verticalSizeClass
    @StateObject private var viewModel: PracticeViewModel
    @State private var cardOffset: CGSize = .zero
    @State private var showingSettings = false
    /// 极速模式倒计时进度条（1 → 0），仅用于视觉提示；真正的超时判定由 .task 触发。
    @State private var speedBar: Double = 1
    /// 极速倒计时时钟：非 active（退后台 / 折叠屏切屏）时暂停，回来后从剩余时间继续。
    @State private var speedClock = SpeedCountdownClock()
    /// 练习页容器尺寸，用于计算卡片飞出距离。
    @State private var containerSize: CGSize = .zero

    init(module: any LearningModule, store: LocalLearningStore, sessionType: SessionType) {
        _viewModel = StateObject(
            wrappedValue: PracticeViewModel(module: module, store: store, sessionType: sessionType)
        )
    }

    var body: some View {
        Group {
            if let summary = viewModel.summary {
                SessionSummaryView(
                    summary: summary,
                    onRestart: { viewModel.restart() },
                    onReviewMistakes: { viewModel.restart(as: .mistake) },
                    onAdjustGoal: { showingSettings = true },
                    onClose: { dismiss() }
                )
            } else {
                practiceBody
            }
        }
        .sheet(isPresented: $showingSettings) {
            NavigationStack {
                SettingsView()
            }
        }
        .navigationBarTitleDisplayMode(.inline)
        // 只保留一个退出入口（用户反馈 R19：系统返回 + 右上 ✕ 重复）。
        // 已作答时先结算显示本次总结，学习记录不悄悄丢弃；总结页/未作答时直接返回。
        .navigationBarBackButtonHidden(true)
        .toolbar {
            ToolbarItem(placement: .topBarLeading) {
                Button {
                    if viewModel.summary == nil, viewModel.hasAnsweredThisSession {
                        viewModel.finishEarly()
                    } else {
                        dismiss()
                    }
                } label: {
                    Image(systemName: "chevron.left")
                }
                .accessibilityLabel(
                    viewModel.summary == nil && viewModel.hasAnsweredThisSession
                        ? "结束练习并查看总结"
                        : "返回"
                )
            }
        }
        .onChange(of: viewModel.currentQuestion?.id) {
            withAnimation(reduceMotion ? nil : .spring(response: 0.32, dampingFraction: 0.82)) {
                cardOffset = .zero
            }
        }
        // 极速模式：每道题重新计时，限时到点自动判错并进入下一题（PDM §5.4）。
        .task(id: speedTaskKey) {
            guard viewModel.isSpeedMode, let question = viewModel.currentQuestion else { return }

            let limit = Double(viewModel.speedTimeLimit)
            speedClock.sync(questionID: question.id, limit: limit, now: Date())
            let remaining = speedClock.remaining

            // 先把进度条无动画地定格在剩余比例（暂停时保持静止）。
            var freeze = Transaction()
            freeze.disablesAnimations = true
            withTransaction(freeze) {
                speedBar = limit > 0 ? remaining / limit : 0
            }

            // 非 active 时不走表：切屏 / 退后台不会被判超时。
            guard scenePhase == .active, !viewModel.isLocked else { return }

            speedClock.resume(now: Date())
            if !reduceMotion {
                withAnimation(.linear(duration: remaining)) { speedBar = 0 }
            }

            try? await Task.sleep(for: .seconds(remaining))
            guard !Task.isCancelled, !viewModel.isLocked else { return }
            viewModel.submitTimeout()
        }
    }

    /// 题目 id 变化、会话结束或前后台切换都会让计时任务重启/停止。
    private var speedTaskKey: String {
        "\(viewModel.currentQuestion?.id ?? "summary")|\(scenePhase == .active)"
    }

    private var practiceBody: some View {
        ZStack {
            feedbackBackground

            if verticalSizeClass == .compact {
                // 矮屏（iPhone 横屏等）：信息栏放左侧，把全部高度留给滑动区。
                HStack(spacing: 18) {
                    VStack(spacing: 12) {
                        progressHeader
                        Spacer(minLength: 0)
                        feedbackFooter
                    }
                    .frame(maxWidth: 260)

                    questionArea
                }
                .padding(18)
            } else {
                VStack(spacing: 18) {
                    progressHeader
                    questionArea
                    feedbackFooter
                }
                .padding(18)
            }
        }
        .background(AppTheme.page.ignoresSafeArea())
        .onGeometryChange(for: CGSize.self) { proxy in
            proxy.size
        } action: { newSize in
            containerSize = newSize
        }
    }

    @ViewBuilder
    private var questionArea: some View {
        if let question = viewModel.currentQuestion {
            swipeQuestion(question)
        } else {
            VStack {
                Spacer(minLength: 8)
                EmptyStateView(
                    systemImage: "rectangle.stack.badge.questionmark",
                    title: "暂无题目",
                    message: "请回到设置检查练习范围。"
                )
                Spacer(minLength: 8)
            }
        }
    }

    private var progressHeader: some View {
        VStack(spacing: 10) {
            HStack {
                VStack(alignment: .leading, spacing: 4) {
                    Text(viewModel.session.sessionType.title)
                        .font(.headline)
                        .foregroundStyle(AppTheme.ink)
                    Text("看假名，向正确读音滑动")
                        .font(.caption)
                        .foregroundStyle(AppTheme.secondaryInk)
                }

                Spacer()

                Text(viewModel.progressText)
                    .font(.subheadline.weight(.semibold))
                    .foregroundStyle(AppTheme.secondaryInk)
            }

            ProgressView(value: viewModel.progressValue)
                .tint(AppTheme.blue)

            if viewModel.isSpeedMode {
                speedCountdown
            }
        }
    }

    private var speedCountdown: some View {
        HStack(spacing: 8) {
            Image(systemName: "bolt.fill")
                .font(.caption.weight(.bold))
                .foregroundStyle(AppTheme.violet)
            ProgressView(value: speedBar)
                .tint(AppTheme.violet)
            Text("限时 \(viewModel.speedTimeLimit)s")
                .font(.caption2.weight(.semibold))
                .foregroundStyle(AppTheme.secondaryInk)
                .monospacedDigit()
        }
        .accessibilityLabel("极速模式，每题限时 \(viewModel.speedTimeLimit) 秒")
    }

    private func swipeQuestion(_ question: PracticeQuestion) -> some View {
        GeometryReader { geo in
            let layout = SwipeLayout.make(size: geo.size)
            VStack(spacing: layout.spacing) {
                directionOption(.up, question: question, width: layout.cardSize, height: layout.optionHeight, scale: layout.optionScale)

                HStack(spacing: layout.spacing) {
                    directionOption(.left, question: question, width: layout.sideWidth, height: layout.cardSize, scale: layout.optionScale)

                    kanaCard(question, size: layout.cardSize, fontSize: layout.fontSize)
                        .gesture(cardGesture)
                        .accessibilityLabel("当前假名 \(question.prompt.value)")
                        .accessibilityHint("向正确读音方向滑动")

                    directionOption(.right, question: question, width: layout.sideWidth, height: layout.cardSize, scale: layout.optionScale)
                }

                directionOption(.down, question: question, width: layout.cardSize, height: layout.optionHeight, scale: layout.optionScale)
            }
            .frame(maxWidth: .infinity, maxHeight: .infinity)
        }
    }

    private func kanaCard(_ question: PracticeQuestion, size: CGFloat, fontSize: CGFloat) -> some View {
        Text(question.prompt.value)
            .font(.system(size: fontSize, weight: .bold, design: .rounded))
            .foregroundStyle(AppTheme.ink)
            .frame(width: size, height: size)
            .background(AppTheme.panel, in: RoundedRectangle(cornerRadius: 20))
            .overlay(
                RoundedRectangle(cornerRadius: 20)
                    .stroke(AppTheme.line, lineWidth: 1)
            )
            .shadow(color: .black.opacity(0.08), radius: 18, y: 8)
            .offset(cardOffset)
            .rotationEffect(.degrees(Double(cardOffset.width / 24)))
            .animation(reduceMotion ? nil : .spring(response: 0.28, dampingFraction: 0.82), value: cardOffset)
    }

    private var cardGesture: some Gesture {
        DragGesture(minimumDistance: 8)
            .onChanged { value in
                guard !viewModel.isLocked else { return }
                cardOffset = value.translation
            }
            .onEnded { value in
                guard !viewModel.isLocked else { return }
                guard let direction = direction(from: value.translation) else {
                    withAnimation(reduceMotion ? nil : .spring(response: 0.28, dampingFraction: 0.7)) {
                        cardOffset = .zero
                    }
                    return
                }

                withAnimation(reduceMotion ? nil : .easeOut(duration: 0.18)) {
                    cardOffset = exitOffset(for: direction)
                }
                viewModel.submit(direction: direction)
            }
    }

    private func directionOption(
        _ direction: SwipeDirection,
        question: PracticeQuestion,
        width: CGFloat,
        height: CGFloat,
        scale: CGFloat
    ) -> some View {
        let option = question.option(for: direction)
        let state = optionState(for: direction)

        return Button {
            guard !viewModel.isLocked else { return }
            withAnimation(reduceMotion ? nil : .easeOut(duration: 0.18)) {
                cardOffset = exitOffset(for: direction)
            }
            viewModel.submit(direction: direction)
        } label: {
            HStack(spacing: 8) {
                Image(systemName: direction.systemImage)
                    .font(.caption.weight(.bold))
                Text(option?.label ?? "--")
                    .font((scale >= 1.2 ? Font.title : scale >= 1.08 ? Font.title2 : Font.title3).weight(.bold))
                    .lineLimit(1)
                    .minimumScaleFactor(0.72)
                if let symbol = state.symbol {
                    Image(systemName: symbol)
                        .font(.caption.weight(.bold))
                }
            }
            .foregroundStyle(state.foreground)
            .frame(width: width, height: height)
            .background(state.background, in: RoundedRectangle(cornerRadius: 14))
            .overlay(
                RoundedRectangle(cornerRadius: 14)
                    .stroke(state.border, lineWidth: 1.5)
            )
        }
        .buttonStyle(.plain)
        .disabled(viewModel.isLocked)
        .accessibilityLabel("\(direction.title)方，\(option?.label ?? "无选项")")
        .accessibilityValue(accessibilityValue(for: direction))
    }

    /// 不以颜色作为唯一反馈（PDM §13.4）：让 VoiceOver 也能读出对错。
    private func accessibilityValue(for direction: SwipeDirection) -> String {
        guard let feedback = viewModel.feedback else { return "" }
        if direction == feedback.correctDirection {
            return "正确答案"
        }
        if !feedback.isCorrect, direction == feedback.selectedDirection {
            return "你的选择，错误"
        }
        return ""
    }

    @ViewBuilder
    private var feedbackFooter: some View {
        if let feedback = viewModel.feedback {
            VStack(spacing: 10) {
                HStack(spacing: 8) {
                    Image(systemName: feedback.isCorrect ? "checkmark.circle.fill" : "xmark.circle.fill")
                    Text(feedback.title)
                        .font(.headline)
                    Text(feedback.detail)
                        .font(.subheadline)
                }
                .foregroundStyle(feedback.isCorrect ? AppTheme.mint : AppTheme.coral)
                .frame(maxWidth: .infinity)
                .frame(minHeight: 34)

                if !feedback.isCorrect {
                    Button {
                        viewModel.continueAfterFeedback()
                    } label: {
                        // 文字用 page 而非固定白色：深色模式下 ink 接近白色，白字会不可读；
                        // 高度 44pt 满足最小命中目标。
                        Text("继续")
                            .font(.subheadline.weight(.semibold))
                            .frame(width: 96, height: 44)
                            .background(AppTheme.ink, in: RoundedRectangle(cornerRadius: 8))
                            .foregroundStyle(AppTheme.page)
                    }
                    .buttonStyle(.plain)
                    .opacity(viewModel.isLocked ? 1 : 0)
                }
            }
        } else {
            Text("滑动中央卡片，或点选任一方向")
                .font(.footnote)
                .foregroundStyle(AppTheme.secondaryInk)
                .frame(maxWidth: .infinity)
                .frame(minHeight: 44)
        }
    }

    private var feedbackBackground: some View {
        let color: Color
        if let feedback = viewModel.feedback {
            color = feedback.isCorrect ? AppTheme.mint.opacity(0.16) : AppTheme.coral.opacity(0.16)
        } else {
            color = AppTheme.page
        }

        return color.ignoresSafeArea()
            .animation(reduceMotion ? nil : .easeOut(duration: 0.16), value: viewModel.feedback?.id)
    }

    private func optionState(for direction: SwipeDirection) -> OptionVisualState {
        guard let feedback = viewModel.feedback else {
            return .normal
        }

        if direction == feedback.correctDirection {
            return .correct
        }

        if !feedback.isCorrect, direction == feedback.selectedDirection {
            return .wrong
        }

        return .dimmed
    }

    private func direction(from translation: CGSize) -> SwipeDirection? {
        let minimumDistance: CGFloat = 48
        let horizontal = translation.width
        let vertical = translation.height

        guard max(abs(horizontal), abs(vertical)) >= minimumDistance else {
            return nil
        }

        if abs(horizontal) > abs(vertical) {
            return horizontal > 0 ? .right : .left
        }
        return vertical > 0 ? .down : .up
    }

    private func exitOffset(for direction: SwipeDirection) -> CGSize {
        SwipeLayout.exitOffset(for: direction, container: containerSize)
    }
}

private struct OptionVisualState {
    let foreground: Color
    let background: Color
    let border: Color
    var symbol: String?

    static let normal = OptionVisualState(
        foreground: AppTheme.ink,
        background: AppTheme.panel,
        border: AppTheme.line
    )
    static let correct = OptionVisualState(
        foreground: AppTheme.mint,
        background: AppTheme.mint.opacity(0.14),
        border: AppTheme.mint.opacity(0.75),
        symbol: "checkmark.circle.fill"
    )
    static let wrong = OptionVisualState(
        foreground: AppTheme.coral,
        background: AppTheme.coral.opacity(0.14),
        border: AppTheme.coral.opacity(0.75),
        symbol: "xmark.circle.fill"
    )
    static let dimmed = OptionVisualState(
        foreground: AppTheme.secondaryInk.opacity(0.55),
        background: AppTheme.panel.opacity(0.72),
        border: AppTheme.line
    )
}

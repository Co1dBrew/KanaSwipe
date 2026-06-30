import SwiftUI

struct PracticeView: View {
    @Environment(\.dismiss) private var dismiss
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @StateObject private var viewModel: PracticeViewModel
    @State private var cardOffset: CGSize = .zero
    @State private var showingSettings = false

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
        .toolbar {
            ToolbarItem(placement: .topBarTrailing) {
                Button {
                    dismiss()
                } label: {
                    Image(systemName: "xmark")
                }
                .accessibilityLabel("结束练习")
            }
        }
        .onChange(of: viewModel.currentQuestion?.id) {
            withAnimation(reduceMotion ? nil : .spring(response: 0.32, dampingFraction: 0.82)) {
                cardOffset = .zero
            }
        }
    }

    private var practiceBody: some View {
        ZStack {
            feedbackBackground

            VStack(spacing: 18) {
                progressHeader

                if let question = viewModel.currentQuestion {
                    swipeQuestion(question)
                } else {
                    Spacer(minLength: 8)
                    EmptyStateView(
                        systemImage: "rectangle.stack.badge.questionmark",
                        title: "暂无题目",
                        message: "请回到设置检查练习范围。"
                    )
                    Spacer(minLength: 8)
                }

                feedbackFooter
            }
            .padding(18)
        }
        .background(AppTheme.page.ignoresSafeArea())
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
        }
    }

    private func swipeQuestion(_ question: PracticeQuestion) -> some View {
        GeometryReader { geo in
            let layout = swipeLayout(for: geo.size.width)
            VStack(spacing: layout.spacing) {
                directionOption(.up, question: question, width: layout.cardSize, height: layout.optionHeight)

                HStack(spacing: layout.spacing) {
                    directionOption(.left, question: question, width: layout.sideWidth, height: layout.cardSize)

                    kanaCard(question, size: layout.cardSize, fontSize: layout.fontSize)
                        .gesture(cardGesture)
                        .accessibilityLabel("当前假名 \(question.prompt.value)")
                        .accessibilityHint("向正确读音方向滑动")

                    directionOption(.right, question: question, width: layout.sideWidth, height: layout.cardSize)
                }

                directionOption(.down, question: question, width: layout.cardSize, height: layout.optionHeight)
            }
            .frame(maxWidth: .infinity, maxHeight: .infinity)
        }
    }

    /// 根据可用宽度自适应计算滑动卡片与四方向选项的尺寸，
    /// 让中央卡片尽量大且在各尺寸 iPhone 上都不溢出（修复原先固定 154pt 偏小、且在小屏会超宽的问题）。
    private func swipeLayout(for width: CGFloat) -> SwipeLayout {
        let spacing: CGFloat = 14
        let sideWidth = min(max(width * 0.18, 56), 78)
        let cardSize = max(min(width - sideWidth * 2 - spacing * 2, 250), 120)
        return SwipeLayout(
            cardSize: cardSize,
            sideWidth: sideWidth,
            spacing: spacing,
            fontSize: cardSize * 0.52,
            optionHeight: 58
        )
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
        height: CGFloat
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
                    .font(.title3.weight(.bold))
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
                        Text("继续")
                            .font(.subheadline.weight(.semibold))
                            .frame(width: 96, height: 38)
                            .background(AppTheme.ink, in: RoundedRectangle(cornerRadius: 8))
                            .foregroundStyle(.white)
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
        switch direction {
        case .up:
            return CGSize(width: 0, height: -420)
        case .down:
            return CGSize(width: 0, height: 420)
        case .left:
            return CGSize(width: -320, height: 0)
        case .right:
            return CGSize(width: 320, height: 0)
        }
    }
}

private struct SwipeLayout {
    let cardSize: CGFloat
    let sideWidth: CGFloat
    let spacing: CGFloat
    let fontSize: CGFloat
    let optionHeight: CGFloat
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

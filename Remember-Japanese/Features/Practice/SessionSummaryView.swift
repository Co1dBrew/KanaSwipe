import SwiftUI

struct SessionSummaryView: View {
    let summary: SessionSummary
    let onRestart: () -> Void
    let onReviewMistakes: () -> Void
    let onAdjustGoal: () -> Void
    let onClose: () -> Void

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 18) {
                header
                metrics
                masteryProgress
                mistakes
                actions
            }
            .padding(18)
            .readableContentWidth()
        }
        .background(AppTheme.page.ignoresSafeArea())
        .navigationTitle("练习结果")
    }

    private var header: some View {
        VStack(alignment: .leading, spacing: 8) {
            Text(summary.correctRate >= 0.85 ? "这一轮很稳" : "这一轮值得复盘")
                .font(.largeTitle.weight(.bold))
                .foregroundStyle(AppTheme.ink)

            Text("完成 \(summary.attempts.count) 题，用时 \(summary.duration.compactDurationText)。")
                .font(.subheadline)
                .foregroundStyle(AppTheme.secondaryInk)
        }
    }

    private var metrics: some View {
        LazyVGrid(columns: [GridItem(.adaptive(minimum: AppLayout.metricTileMinWidth), spacing: 12)], spacing: 12) {
            MetricTile(
                title: "正确率",
                value: summary.correctRate.percentText,
                systemImage: "target",
                tint: AppTheme.mint
            )

            MetricTile(
                title: "平均反应",
                value: summary.averageResponseTimeMs.secondsText,
                systemImage: "timer",
                tint: AppTheme.amber
            )

            MetricTile(
                title: "答对",
                value: "\(summary.session.correctCount)",
                systemImage: "checkmark.circle.fill",
                tint: AppTheme.blue
            )

            MetricTile(
                title: "错题",
                value: "\(summary.session.wrongCount)",
                systemImage: "xmark.circle.fill",
                tint: AppTheme.coral
            )

            if summary.session.sessionType == .speed {
                MetricTile(
                    title: "超时",
                    value: "\(summary.timeoutCount)",
                    systemImage: "hourglass",
                    tint: AppTheme.violet
                )
            }
        }
    }

    @ViewBuilder
    private var masteryProgress: some View {
        if !summary.leveledUp.isEmpty {
            VStack(alignment: .leading, spacing: 12) {
                Label("掌握提升", systemImage: "arrow.up.circle.fill")
                    .font(.headline)
                    .foregroundStyle(AppTheme.mint)

                LazyVGrid(columns: [GridItem(.adaptive(minimum: 58), spacing: 10)], spacing: 10) {
                    ForEach(summary.leveledUp) { kana in
                        VStack(spacing: 4) {
                            Text(kana.prompt)
                                .font(.system(size: 30, weight: .bold))
                                .foregroundStyle(AppTheme.ink)
                            Text(kana.reading)
                                .font(.caption2.weight(.semibold))
                                .foregroundStyle(AppTheme.secondaryInk)
                        }
                        .frame(maxWidth: .infinity)
                        .padding(.vertical, 10)
                        .background(AppTheme.mint.opacity(0.12), in: RoundedRectangle(cornerRadius: 8))
                    }
                }
            }
        }
    }

    @ViewBuilder
    private var mistakes: some View {
        if summary.mistakes.isEmpty {
            EmptyStateView(
                systemImage: "checkmark.seal",
                title: "没有错题",
                message: "这轮可以直接继续下一组。"
            )
        } else {
            VStack(alignment: .leading, spacing: 12) {
                Text("本轮错题")
                    .font(.headline)
                    .foregroundStyle(AppTheme.ink)

                ForEach(summary.mistakes.prefix(8)) { attempt in
                    HStack {
                        Text(attempt.prompt)
                            .font(.system(size: 32, weight: .bold))
                            .frame(width: 54)

                        VStack(alignment: .leading, spacing: 4) {
                            Text("正确：\(attempt.correctAnswer)")
                                .font(.subheadline.weight(.semibold))
                                .foregroundStyle(AppTheme.ink)
                            Text("选择：\(attempt.selectedAnswer)")
                                .font(.caption)
                                .foregroundStyle(AppTheme.secondaryInk)
                        }

                        Spacer()
                    }
                    .padding(12)
                    .background(AppTheme.panel, in: RoundedRectangle(cornerRadius: 8))
                    .overlay(
                        RoundedRectangle(cornerRadius: 8)
                            .stroke(AppTheme.line, lineWidth: 1)
                    )
                }
            }
        }
    }

    private var actions: some View {
        VStack(spacing: 12) {
            Button(action: onRestart) {
                PrimaryActionButton(title: "再来一轮", systemImage: "arrow.clockwise", tint: AppTheme.blue)
            }
            .buttonStyle(.plain)

            Button(action: onReviewMistakes) {
                PrimaryActionButton(title: "复习错题", systemImage: "exclamationmark.arrow.triangle.2.circlepath", tint: AppTheme.coral)
            }
            .buttonStyle(.plain)
            .disabled(summary.mistakes.isEmpty)
            .opacity(summary.mistakes.isEmpty ? 0.45 : 1)

            Button(action: onAdjustGoal) {
                Text("调整今日目标")
                    .font(.headline)
                    .foregroundStyle(AppTheme.ink)
                    .frame(maxWidth: .infinity)
                    .frame(height: 50)
                    .background(AppTheme.panel, in: RoundedRectangle(cornerRadius: 8))
                    .overlay(
                        RoundedRectangle(cornerRadius: 8)
                            .stroke(AppTheme.line, lineWidth: 1)
                    )
            }
            .buttonStyle(.plain)

            Button(action: onClose) {
                Text("回到首页")
                    .font(.headline)
                    .foregroundStyle(AppTheme.ink)
                    .frame(maxWidth: .infinity)
                    .frame(height: 50)
                    .background(AppTheme.panel, in: RoundedRectangle(cornerRadius: 8))
                    .overlay(
                        RoundedRectangle(cornerRadius: 8)
                            .stroke(AppTheme.line, lineWidth: 1)
                    )
            }
            .buttonStyle(.plain)
        }
    }
}

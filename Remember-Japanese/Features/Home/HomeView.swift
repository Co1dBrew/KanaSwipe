import SwiftUI

struct HomeView: View {
    @EnvironmentObject private var store: LocalLearningStore
    @Environment(\.dynamicTypeSize) private var dynamicTypeSize

    let module: KanaBasicModule

    private var items: [LearningItem] {
        module.selectableItems(scope: store.settings.scope, groups: store.settings.kanaGroups)
    }

    private var stats: StatsSnapshot {
        StatsService.snapshot(store: store, items: items, moduleId: module.id)
    }

    private var topMistakeItems: [LearningItem] {
        stats.topMistakeItemIds.compactMap { module.item(withId: $0) }
    }

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 18) {
                header
                todayGoal
                actions
                metricGrid
                topMistakes
            }
            .padding(18)
            .readableContentWidth()
        }
        .background(AppTheme.page.ignoresSafeArea())
        .navigationTitle("KanaSwipe")
        // 页面内容已有自己的大标题，导航栏用 inline，避免两个大标题叠在一起。
        .navigationBarTitleDisplayMode(.inline)
        .toolbar {
            ToolbarItem(placement: .topBarLeading) {
                NavigationLink(value: AppRoute.stats(moduleId: module.id)) {
                    Image(systemName: "chart.bar.fill")
                }
                .accessibilityLabel("学习统计")
            }
            ToolbarItem(placement: .topBarTrailing) {
                NavigationLink(value: AppRoute.moduleCenter) {
                    Image(systemName: "square.stack.3d.up.fill")
                }
                .accessibilityLabel("模块中心")
            }
        }
    }

    private var header: some View {
        VStack(alignment: .leading, spacing: 8) {
            Text("今天练 \(store.settings.scope.title)")
                .font(.largeTitle.weight(.bold))
                .foregroundStyle(AppTheme.ink)
                .lineLimit(2)
                .minimumScaleFactor(0.75)

            Text("连续学习 \(stats.streakDays) 天，今日已完成 \(stats.todayCompleted) / \(store.settings.dailyQuestionTarget) 题")
                .font(.subheadline)
                .foregroundStyle(AppTheme.secondaryInk)
                .fixedSize(horizontal: false, vertical: true)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
    }

    private var todayGoal: some View {
        VStack(alignment: .leading, spacing: 14) {
            HStack {
                VStack(alignment: .leading, spacing: 5) {
                    Text("今日目标")
                        .font(.headline)
                        .foregroundStyle(AppTheme.ink)

                    Text("到期复习 \(stats.dueReviewCount) 个，新学 \(store.settings.dailyNewCount) 个")
                        .font(.subheadline)
                        .foregroundStyle(AppTheme.secondaryInk)
                }

                Spacer()

                Text("\(Int(progress * 100))%")
                    .font(.title3.weight(.bold))
                    .foregroundStyle(AppTheme.blue)
            }

            ProgressView(value: progress)
                .tint(AppTheme.blue)

            NavigationLink(value: AppRoute.practice(moduleId: module.id, sessionType: .daily)) {
                PrimaryActionButton(title: "开始今日练习", systemImage: "play.fill", tint: AppTheme.blue)
            }
            .buttonStyle(.plain)
        }
        .padding(16)
        .background(AppTheme.panel, in: RoundedRectangle(cornerRadius: 8))
        .overlay(
            RoundedRectangle(cornerRadius: 8)
                .stroke(AppTheme.line, lineWidth: 1)
        )
    }

    private var progress: Double {
        guard store.settings.dailyQuestionTarget > 0 else { return 0 }
        return min(Double(stats.todayCompleted) / Double(store.settings.dailyQuestionTarget), 1)
    }

    private var actions: some View {
        // 辅助功能大字号下一行放不下三个按钮，改为纵向排列；
        // 常规字号的窄屏靠 minimumScaleFactor 收缩，保持一行。
        Group {
            if dynamicTypeSize.isAccessibilitySize {
                VStack(spacing: 10) { actionLinks }
            } else {
                HStack(spacing: 12) { actionLinks }
            }
        }
    }

    @ViewBuilder
    private var actionLinks: some View {
        Group {
            NavigationLink(value: AppRoute.practice(moduleId: module.id, sessionType: .mistake)) {
                quickAction(title: "错题复习", systemImage: "arrow.counterclockwise", tint: AppTheme.coral)
            }
            .buttonStyle(.plain)

            NavigationLink(value: AppRoute.practice(moduleId: module.id, sessionType: .free)) {
                quickAction(title: "自由练习", systemImage: "shuffle", tint: AppTheme.violet)
            }
            .buttonStyle(.plain)

            NavigationLink(value: AppRoute.practice(moduleId: module.id, sessionType: .speed)) {
                quickAction(title: "极速模式", systemImage: "bolt.fill", tint: AppTheme.amber)
            }
            .buttonStyle(.plain)
        }
    }

    private func quickAction(title: String, systemImage: String, tint: Color) -> some View {
        HStack(spacing: 10) {
            Image(systemName: systemImage)
                .font(.headline)
                .foregroundStyle(tint)
            Text(title)
                .font(.subheadline.weight(.semibold))
                .foregroundStyle(AppTheme.ink)
                .lineLimit(1)
                .minimumScaleFactor(0.78)
        }
        .padding(.horizontal, 6)
        .frame(maxWidth: .infinity)
        .frame(minHeight: 48)
        .background(AppTheme.panel, in: RoundedRectangle(cornerRadius: 8))
        .overlay(
            RoundedRectangle(cornerRadius: 8)
                .stroke(AppTheme.line, lineWidth: 1)
        )
    }

    private var metricGrid: some View {
        LazyVGrid(columns: [GridItem(.adaptive(minimum: AppLayout.metricTileMinWidth), spacing: 12)], spacing: 12) {
            MetricTile(
                title: "今日正确率",
                value: stats.todayCorrectRate.percentText,
                systemImage: "target",
                tint: AppTheme.mint
            )

            MetricTile(
                title: "已掌握",
                value: "\(stats.masteredCount)/\(stats.totalItems)",
                systemImage: "checkmark.seal.fill",
                tint: AppTheme.blue
            )

            MetricTile(
                title: "错题数",
                value: "\(stats.mistakeCount)",
                systemImage: "exclamationmark.triangle.fill",
                tint: AppTheme.coral
            )

            MetricTile(
                title: "平均反应",
                value: stats.averageResponseTimeMs.secondsText,
                systemImage: "timer",
                tint: AppTheme.amber
            )
        }
    }

    @ViewBuilder
    private var topMistakes: some View {
        if topMistakeItems.isEmpty {
            EmptyStateView(
                systemImage: "sparkles",
                title: "还没有错题",
                message: "完成一轮练习后，这里会显示最需要复习的假名。"
            )
        } else {
            VStack(alignment: .leading, spacing: 12) {
                Text("最近容易错")
                    .font(.headline)
                    .foregroundStyle(AppTheme.ink)

                HStack(spacing: 10) {
                    ForEach(topMistakeItems) { item in
                        VStack(spacing: 6) {
                            Text(item.displayText)
                                .font(.system(size: 34, weight: .bold))
                            Text(item.primaryAnswer)
                                .font(.caption.weight(.semibold))
                                .foregroundStyle(AppTheme.secondaryInk)
                        }
                        .frame(maxWidth: .infinity)
                        .padding(.vertical, 12)
                        .background(AppTheme.panel, in: RoundedRectangle(cornerRadius: 8))
                        .overlay(
                            RoundedRectangle(cornerRadius: 8)
                                .stroke(AppTheme.line, lineWidth: 1)
                        )
                    }
                }
            }
        }
    }
}

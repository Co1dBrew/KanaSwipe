import SwiftUI

/// 独立统计页（PDM §10.14）：按模块 + 时间范围 + 练习模式查看学习数据。
struct StatsView: View {
    @EnvironmentObject private var store: LocalLearningStore

    let module: KanaBasicModule

    @State private var range: StatsRange = .week
    @State private var mode: SessionType?

    private var scopedItems: [LearningItem] {
        module.selectableItems(scope: store.settings.scope, groups: store.settings.kanaGroups)
    }

    private var snapshot: StatsSnapshot {
        StatsService.snapshot(store: store, items: scopedItems, moduleId: module.id)
    }

    private var summary: RangeSummary {
        StatsService.rangeSummary(store: store, moduleId: module.id, range: range, sessionType: mode)
    }

    private var trend: [DayTrendPoint] {
        StatsService.weeklyTrend(store: store, moduleId: module.id, sessionType: mode)
    }

    private var confusions: [ConfusionStat] {
        StatsService.topConfusions(store: store, moduleId: module.id)
    }

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 18) {
                filters
                rangeMetrics
                progressMetrics
                trendChart
                confusionList
            }
            .padding(18)
            .readableContentWidth()
        }
        .background(AppTheme.page.ignoresSafeArea())
        .navigationTitle("学习统计")
    }

    private var filters: some View {
        VStack(alignment: .leading, spacing: 10) {
            Picker("时间范围", selection: $range) {
                ForEach(StatsRange.allCases) { Text($0.title).tag($0) }
            }
            .pickerStyle(.segmented)

            Picker("练习模式", selection: $mode) {
                Text("全部模式").tag(SessionType?.none)
                ForEach(SessionType.allCases) { Text($0.title).tag(SessionType?.some($0)) }
            }
            .pickerStyle(.menu)
            .tint(AppTheme.blue)
        }
    }

    private var rangeMetrics: some View {
        LazyVGrid(columns: [GridItem(.flexible()), GridItem(.flexible()), GridItem(.flexible())], spacing: 12) {
            MetricTile(title: "题数", value: "\(summary.totalAttempts)", systemImage: "sum", tint: AppTheme.blue)
            MetricTile(title: "正确率", value: summary.correctRate.percentText, systemImage: "target", tint: AppTheme.mint)
            MetricTile(title: "平均反应", value: summary.averageResponseTimeMs.secondsText, systemImage: "timer", tint: AppTheme.amber)
        }
    }

    private var progressMetrics: some View {
        LazyVGrid(columns: [GridItem(.flexible()), GridItem(.flexible()), GridItem(.flexible())], spacing: 12) {
            MetricTile(title: "连续天数", value: "\(snapshot.streakDays)", systemImage: "flame.fill", tint: AppTheme.coral)
            MetricTile(title: "已掌握", value: "\(snapshot.masteredCount)/\(snapshot.totalItems)", systemImage: "checkmark.seal.fill", tint: AppTheme.mint)
            MetricTile(title: "错题数", value: "\(snapshot.mistakeCount)", systemImage: "exclamationmark.triangle.fill", tint: AppTheme.coral)
        }
    }

    @ViewBuilder
    private var trendChart: some View {
        let maxTotal = max(trend.map(\.total).max() ?? 0, 1)
        VStack(alignment: .leading, spacing: 12) {
            Text("最近 7 天")
                .font(.headline)
                .foregroundStyle(AppTheme.ink)

            HStack(alignment: .bottom, spacing: 8) {
                ForEach(trend) { point in
                    VStack(spacing: 6) {
                        Text(point.total > 0 ? "\(point.total)" : "")
                            .font(.caption2)
                            .foregroundStyle(AppTheme.secondaryInk)
                        RoundedRectangle(cornerRadius: 5)
                            .fill(point.total > 0 ? AppTheme.blue : AppTheme.line)
                            .frame(height: barHeight(point.total, max: maxTotal))
                        Text(weekdayLabel(point.date))
                            .font(.caption2)
                            .foregroundStyle(AppTheme.secondaryInk)
                    }
                    .frame(maxWidth: .infinity)
                }
            }
            .frame(height: 130)
            .accessibilityLabel("最近 7 天每日答题数量趋势")
        }
        .padding(16)
        .background(AppTheme.panel, in: RoundedRectangle(cornerRadius: 8))
        .overlay(RoundedRectangle(cornerRadius: 8).stroke(AppTheme.line, lineWidth: 1))
    }

    @ViewBuilder
    private var confusionList: some View {
        VStack(alignment: .leading, spacing: 12) {
            Text("高频混淆")
                .font(.headline)
                .foregroundStyle(AppTheme.ink)

            if confusions.isEmpty {
                EmptyStateView(
                    systemImage: "checkmark.seal",
                    title: "还没有混淆记录",
                    message: "答错并选错读音后，这里会显示最容易混淆的组合。"
                )
            } else {
                ForEach(confusions) { stat in
                    HStack {
                        Text(module.item(withId: stat.itemId)?.displayText ?? stat.itemId)
                            .font(.system(size: 28, weight: .bold))
                            .frame(width: 46)
                        VStack(alignment: .leading, spacing: 2) {
                            Text("常被读成 \(stat.confusedWith)")
                                .font(.subheadline.weight(.semibold))
                                .foregroundStyle(AppTheme.ink)
                            Text("\(stat.count) 次")
                                .font(.caption)
                                .foregroundStyle(AppTheme.secondaryInk)
                        }
                        Spacer()
                    }
                    .padding(12)
                    .background(AppTheme.panel, in: RoundedRectangle(cornerRadius: 8))
                    .overlay(RoundedRectangle(cornerRadius: 8).stroke(AppTheme.line, lineWidth: 1))
                }
            }
        }
    }

    private func barHeight(_ value: Int, max: Int) -> CGFloat {
        let ratio = CGFloat(value) / CGFloat(max)
        return 8 + ratio * 82
    }

    private func weekdayLabel(_ date: Date) -> String {
        let symbols = ["日", "一", "二", "三", "四", "五", "六"]
        let index = Calendar.current.component(.weekday, from: date) - 1
        return symbols.indices.contains(index) ? symbols[index] : ""
    }
}

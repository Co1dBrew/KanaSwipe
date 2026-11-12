import SwiftUI

struct KanaChartView: View {
    @EnvironmentObject private var store: LocalLearningStore
    @State private var selectedScope: KanaPracticeScope = .hiragana
    @State private var selectedItem: LearningItem?
    @Environment(\.horizontalSizeClass) private var horizontalSizeClass

    /// regular 宽度（折叠屏内屏 / iPad）下格子更大，字号随之放大。
    private var isWide: Bool { horizontalSizeClass == .regular }

    let module: KanaBasicModule

    private let columns = Array(repeating: GridItem(.flexible(), spacing: 8), count: 5)

    private var items: [LearningItem] {
        module.selectableItems(scope: selectedScope, groups: store.settings.kanaGroups)
    }

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 16) {
                header
                scopePicker
                chartGrid
                legend
            }
            .padding(18)
            .readableContentWidth()
        }
        .background(AppTheme.page.ignoresSafeArea())
        .navigationTitle("假名表")
        // 页面内容已有自己的大标题，导航栏用 inline，避免两个大标题叠在一起。
        .navigationBarTitleDisplayMode(.inline)
        .sheet(item: $selectedItem) { item in
            KanaDetailView(item: item, progress: store.progress(for: item))
                .presentationDetents([.medium])
        }
    }

    private var header: some View {
        VStack(alignment: .leading, spacing: 8) {
            Text("假名表")
                .font(.largeTitle.weight(.bold))
                .foregroundStyle(AppTheme.ink)

            Text("查看读音、行列和掌握状态。")
                .font(.subheadline)
                .foregroundStyle(AppTheme.secondaryInk)
        }
    }

    private var scopePicker: some View {
        Picker("假名类型", selection: $selectedScope) {
            Text("平假名").tag(KanaPracticeScope.hiragana)
            Text("片假名").tag(KanaPracticeScope.katakana)
        }
        .pickerStyle(.segmented)
    }

    private var chartGrid: some View {
        LazyVGrid(columns: columns, spacing: 8) {
            ForEach(items) { item in
                let progress = store.progress(for: item)
                Button {
                    selectedItem = item
                } label: {
                    // 方形格子：用形状撑满列宽并保持 1:1（宽屏上不再是扁长条），内容叠在上面。
                    // 注意不能直接对内容用 aspectRatio：网格不给定高度时它会按内容理想尺寸收缩，填不满列宽。
                    RoundedRectangle(cornerRadius: 8)
                        .fill(statusColor(progress.status).opacity(0.14))
                        .aspectRatio(1, contentMode: .fit)
                        .overlay {
                            VStack(spacing: 5) {
                                Text(item.displayText)
                                    .font(.system(size: isWide ? 44 : 30, weight: .bold))
                                    .foregroundStyle(AppTheme.ink)
                                Text(item.primaryAnswer)
                                    .font((isWide ? Font.footnote : Font.caption2).weight(.semibold))
                                    .foregroundStyle(AppTheme.secondaryInk)
                            }
                        }
                    .overlay(alignment: .topLeading) {
                        // 非颜色状态提示（PDM §13.4）：图标区分状态，色弱也可辨。
                        Image(systemName: progress.status.systemImage)
                            .font(.system(size: 10, weight: .bold))
                            .foregroundStyle(statusColor(progress.status))
                            .padding(6)
                    }
                    .overlay(
                        RoundedRectangle(cornerRadius: 8)
                            .stroke(statusColor(progress.status).opacity(0.5), lineWidth: 1)
                    )
                }
                .buttonStyle(.plain)
                .accessibilityLabel("\(item.displayText)，读音 \(item.primaryAnswer)，\(progress.status.title)")
            }
        }
    }

    private var legend: some View {
        HStack(spacing: 10) {
            legendItem(.new)
            legendItem(.learning)
            legendItem(.fragile)
            legendItem(.mastered)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding(.top, 4)
    }

    private func legendItem(_ status: MasteryStatus) -> some View {
        HStack(spacing: 5) {
            Image(systemName: status.systemImage)
                .font(.caption2.weight(.bold))
                .foregroundStyle(statusColor(status))
            Text(status.title)
                .font(.caption2)
                .foregroundStyle(AppTheme.secondaryInk)
        }
    }

    private func statusColor(_ status: MasteryStatus) -> Color {
        switch status {
        case .new:
            return AppTheme.secondaryInk
        case .learning:
            return AppTheme.blue
        case .fragile:
            return AppTheme.coral
        case .mastered:
            return AppTheme.mint
        }
    }
}

private struct KanaDetailView: View {
    let item: LearningItem
    let progress: UserItemProgress

    /// 详情页同时呈现平/片假名对照（PDM §5.5 学习卡片）。
    private var pairedKana: String? {
        let key = item.metadata["kanaType"] == "hiragana" ? "katakanaPair" : "hiraganaPair"
        return item.metadata[key]
    }

    var body: some View {
        VStack(alignment: .leading, spacing: 18) {
            HStack(alignment: .firstTextBaseline, spacing: 16) {
                Text(item.displayText)
                    .font(.system(size: 72, weight: .bold))
                    .foregroundStyle(AppTheme.ink)

                VStack(alignment: .leading, spacing: 6) {
                    Text(item.primaryAnswer)
                        .font(.title.weight(.bold))
                    Text("\(item.metadata["row"] ?? "") · \(item.metadata["column"] ?? "")")
                        .font(.subheadline)
                        .foregroundStyle(AppTheme.secondaryInk)
                    if let pairedKana {
                        Text("另一种写法：\(pairedKana)")
                            .font(.subheadline)
                            .foregroundStyle(AppTheme.secondaryInk)
                    }
                    Text(progress.status.title)
                        .font(.caption.weight(.semibold))
                        .foregroundStyle(AppTheme.blue)
                }
            }

            LazyVGrid(columns: [GridItem(.flexible()), GridItem(.flexible())], spacing: 12) {
                MetricTile(title: "出现次数", value: "\(progress.seenCount)", systemImage: "rectangle.stack.fill", tint: AppTheme.blue)
                MetricTile(title: "正确率", value: progress.accuracy.percentText, systemImage: "target", tint: AppTheme.mint)
                MetricTile(title: "错误次数", value: "\(progress.wrongCount)", systemImage: "xmark.circle.fill", tint: AppTheme.coral)
                MetricTile(title: "平均反应", value: progress.averageResponseTimeMs.secondsText, systemImage: "timer", tint: AppTheme.amber)
            }

            Spacer()
        }
        .padding(22)
        .background(AppTheme.page)
    }
}

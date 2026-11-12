import SwiftUI

struct MistakeBookView: View {
    @EnvironmentObject private var store: LocalLearningStore

    let module: KanaBasicModule

    private var mistakeRows: [MistakeRow] {
        module.loadItems().compactMap { item in
            let progress = store.progress(for: item)
            guard progress.wrongCount > 0 else { return nil }
            return MistakeRow(item: item, progress: progress)
        }
        .sorted { lhs, rhs in
            if lhs.progress.wrongCount == rhs.progress.wrongCount {
                return (lhs.progress.lastWrongAt ?? .distantPast) > (rhs.progress.lastWrongAt ?? .distantPast)
            }
            return lhs.progress.wrongCount > rhs.progress.wrongCount
        }
    }

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 16) {
                header

                // 易混淆专项：基于预设混淆组（し/ち/つ、シ/ツ/ソ/ン 等），始终可练。
                NavigationLink(value: AppRoute.practice(moduleId: module.id, sessionType: .confusion)) {
                    PrimaryActionButton(title: "易混淆专项", systemImage: "square.on.square.dashed", tint: AppTheme.violet)
                }
                .buttonStyle(.plain)

                if mistakeRows.isEmpty {
                    EmptyStateView(
                        systemImage: "checkmark.seal",
                        title: "错题本是空的",
                        message: "开始一轮练习后，答错的假名会自动沉淀到这里。"
                    )
                } else {
                    NavigationLink(value: AppRoute.practice(moduleId: module.id, sessionType: .mistake)) {
                        PrimaryActionButton(title: "开始错题复习", systemImage: "arrow.counterclockwise", tint: AppTheme.coral)
                    }
                    .buttonStyle(.plain)

                    ForEach(mistakeRows) { row in
                        MistakeRowView(row: row)
                    }
                }
            }
            .padding(18)
            .readableContentWidth()
        }
        .background(AppTheme.page.ignoresSafeArea())
        .navigationTitle("错题本")
        // 页面内容已有自己的大标题，导航栏用 inline，避免两个大标题叠在一起。
        .navigationBarTitleDisplayMode(.inline)
    }

    private var header: some View {
        VStack(alignment: .leading, spacing: 8) {
            Text("错题本")
                .font(.largeTitle.weight(.bold))
                .foregroundStyle(AppTheme.ink)

            Text("按错误次数、最近错误和混淆读音排序。")
                .font(.subheadline)
                .foregroundStyle(AppTheme.secondaryInk)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
    }
}

private struct MistakeRow: Identifiable {
    let item: LearningItem
    let progress: UserItemProgress

    var id: String { item.id }
}

private struct MistakeRowView: View {
    let row: MistakeRow

    var body: some View {
        HStack(spacing: 14) {
            VStack(spacing: 4) {
                Text(row.item.displayText)
                    .font(.system(size: 42, weight: .bold))
                    .foregroundStyle(AppTheme.ink)
                Text(row.item.primaryAnswer)
                    .font(.caption.weight(.semibold))
                    .foregroundStyle(AppTheme.secondaryInk)
            }
            .frame(width: 70)

            VStack(alignment: .leading, spacing: 8) {
                HStack(spacing: 8) {
                    Label("\(row.progress.wrongCount) 次错误", systemImage: "xmark.circle.fill")
                        .font(.caption.weight(.semibold))
                        .foregroundStyle(AppTheme.coral)

                    Label(row.progress.status.title, systemImage: "chart.bar.fill")
                        .font(.caption.weight(.semibold))
                        .foregroundStyle(statusColor)
                }
                .lineLimit(1)
                .minimumScaleFactor(0.78)

                ProgressView(value: row.progress.accuracy)
                    .tint(statusColor)

                if !row.progress.confusionMap.isEmpty {
                    HStack(spacing: 6) {
                        ForEach(confusionBadges, id: \.self) { badge in
                            Text(badge)
                                .font(.caption2.weight(.semibold))
                                .foregroundStyle(AppTheme.ink)
                                .padding(.horizontal, 8)
                                .padding(.vertical, 4)
                                .background(AppTheme.amber.opacity(0.18), in: Capsule())
                        }
                    }
                }
            }

            Spacer(minLength: 0)
        }
        .padding(14)
        .background(AppTheme.panel, in: RoundedRectangle(cornerRadius: 8))
        .overlay(
            RoundedRectangle(cornerRadius: 8)
                .stroke(AppTheme.line, lineWidth: 1)
        )
    }

    private var confusionBadges: [String] {
        row.progress.confusionMap
            .filter { !$0.key.isEmpty }
            .sorted { $0.value > $1.value }
            .prefix(3)
            .map { "\($0.key) x\($0.value)" }
    }

    private var statusColor: Color {
        switch row.progress.status {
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

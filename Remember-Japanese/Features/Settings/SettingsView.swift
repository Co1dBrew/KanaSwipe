import SwiftUI

struct SettingsView: View {
    @EnvironmentObject private var store: LocalLearningStore
    @AppStorage(AppStorageKeys.hasCompletedOnboarding) private var hasCompletedOnboarding = false
    @State private var showingResetConfirmation = false

    var body: some View {
        Form {
            Section("练习预设") {
                presetRow

                if isCustom {
                    Text("当前为自定义配置")
                        .font(.footnote)
                        .foregroundStyle(AppTheme.secondaryInk)
                }
            }

            Section("练习范围") {
                Picker("内容", selection: $store.settings.scope) {
                    ForEach(KanaPracticeScope.allCases) { scope in
                        Text(scope.title).tag(scope)
                    }
                }

                VStack(alignment: .leading, spacing: 4) {
                    Text(store.settings.scope.subtitle)
                        .font(.footnote)
                        .foregroundStyle(AppTheme.secondaryInk)
                }
            }

            Section("练习字符范围") {
                ForEach(KanaGroup.allCases) { group in
                    Toggle(group.title, isOn: groupBinding(group))
                }
                Text("默认只练清音；掌握后再逐步加入浊音、半浊音、拗音，避免一次太多。")
                    .font(.footnote)
                    .foregroundStyle(AppTheme.secondaryInk)
            }

            Section("每日目标") {
                Stepper(value: $store.settings.dailyQuestionTarget, in: 20...200, step: 10) {
                    settingValueRow(title: "每日题量", value: "\(store.settings.dailyQuestionTarget) 题")
                }

                Picker("每轮题数", selection: $store.settings.roundQuestionCount) {
                    ForEach([10, 20, 30, 50], id: \.self) { count in
                        Text("\(count) 题").tag(count)
                    }
                }

                Stepper(value: $store.settings.dailyNewCount, in: 0...15) {
                    settingValueRow(title: "每日新学", value: "\(store.settings.dailyNewCount) 个")
                }
            }

            Section("极速模式") {
                Stepper(value: $store.settings.speedTimeLimit, in: 2...5) {
                    settingValueRow(title: "每题限时", value: "\(store.settings.speedTimeLimit) 秒")
                }
                Text("极速模式下每题限时作答，超时自动判错并进入下一题。")
                    .font(.footnote)
                    .foregroundStyle(AppTheme.secondaryInk)
            }

            Section("反馈") {
                Toggle("错题回收", isOn: $store.settings.recycleMistakes)
                Toggle("错误后暂停查看", isOn: $store.settings.pauseOnMistake)
                Toggle("触感反馈", isOn: $store.settings.hapticsEnabled)
                Toggle("音效", isOn: $store.settings.soundEnabled)

                Toggle("朗读读音", isOn: $store.settings.speakReadingEnabled)

                VStack(alignment: .leading, spacing: 6) {
                    settingValueRow(title: "朗读语速", value: speechRateText)
                    Slider(value: $store.settings.speechRate, in: 0.5...1.25, step: 0.05) {
                        Text("朗读语速")
                    } minimumValueLabel: {
                        Text("慢").font(.caption2).foregroundStyle(AppTheme.secondaryInk)
                    } maximumValueLabel: {
                        Text("快").font(.caption2).foregroundStyle(AppTheme.secondaryInk)
                    }
                    .tint(AppTheme.blue)
                }
                .disabled(!store.settings.speakReadingEnabled)
                .opacity(store.settings.speakReadingEnabled ? 1 : 0.5)

                Text("划动后用日语语音朗读当前假名的读音，语速默认 0.75 倍。")
                    .font(.footnote)
                    .foregroundStyle(AppTheme.secondaryInk)
            }

            Section("数据") {
                Button {
                    hasCompletedOnboarding = false
                } label: {
                    Label("重新查看新手引导", systemImage: "sparkles")
                }

                Button(role: .destructive) {
                    showingResetConfirmation = true
                } label: {
                    Label("重置学习数据", systemImage: "trash")
                }
            }
        }
        .scrollContentBackground(.hidden)
        .background(AppTheme.page)
        // 覆盖从 TabView 级联下来的 ink tint（用户反馈 R19）：
        // 深色模式下 ink≈白色，会把 Toggle 开启态轨道染成近白，白钮白轨无法分辨；
        // 表单控件统一用 blue，两种外观都清晰可辨。
        .tint(AppTheme.blue)
        .navigationTitle("设置")
        .confirmationDialog("重置学习数据？", isPresented: $showingResetConfirmation, titleVisibility: .visible) {
            Button("重置进度和错题", role: .destructive) {
                store.resetLearningData()
            }
            Button("取消", role: .cancel) {}
        } message: {
            Text("设置会保留，答题记录、掌握度和错题本会清空。")
        }
    }

    private var presetRow: some View {
        HStack(spacing: 10) {
            ForEach(PracticePreset.allCases) { preset in
                Button {
                    store.settings.apply(preset)
                } label: {
                    VStack(spacing: 4) {
                        Text(preset.title)
                            .font(.subheadline.weight(.bold))
                        Text("\(preset.dailyQuestionTarget) / \(preset.dailyNewCount)")
                            .font(.caption2)
                    }
                    .foregroundStyle(isSelected(preset) ? AppTheme.page : AppTheme.ink)
                    .frame(maxWidth: .infinity)
                    .frame(height: 52)
                    .background(
                        isSelected(preset) ? AppTheme.blue : AppTheme.panel,
                        in: RoundedRectangle(cornerRadius: 8)
                    )
                    .overlay(
                        RoundedRectangle(cornerRadius: 8)
                            .stroke(AppTheme.line, lineWidth: 1)
                    )
                }
                .buttonStyle(.plain)
                .accessibilityLabel("\(preset.title)：每日 \(preset.dailyQuestionTarget) 题，新学 \(preset.dailyNewCount) 个")
                .accessibilityAddTraits(isSelected(preset) ? .isSelected : [])
            }
        }
        .padding(.vertical, 2)
    }

    private func settingValueRow(title: String, value: String) -> some View {
        HStack {
            Text(title)
            Spacer()
            Text(value)
                .foregroundStyle(AppTheme.secondaryInk)
        }
    }

    /// 字符集分组开关；保证至少保留一个分组，避免“无题可练”。
    private func groupBinding(_ group: KanaGroup) -> Binding<Bool> {
        Binding(
            get: { store.settings.kanaGroups.contains(group) },
            set: { isOn in
                var groups = store.settings.kanaGroups
                if isOn { groups.insert(group) } else { groups.remove(group) }
                store.settings.kanaGroups = groups.isEmpty ? [.seion] : groups
            }
        )
    }

    private func isSelected(_ preset: PracticePreset) -> Bool {
        store.settings.dailyQuestionTarget == preset.dailyQuestionTarget
            && store.settings.dailyNewCount == preset.dailyNewCount
    }

    private var isCustom: Bool {
        !PracticePreset.allCases.contains(where: isSelected)
    }

    private var speechRateText: String {
        String(format: "%g", (store.settings.speechRate * 100).rounded() / 100) + "x"
    }
}

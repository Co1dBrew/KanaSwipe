import SwiftUI

/// 新用户三步引导（PDM §6.2）：欢迎 → 选择目标预设 → 选择练习范围。
/// 默认推荐：标准 + 平假名 + 每日新学 5 个 + 每日 60 题。完成后进入首页并突出“开始今日练习”。
struct OnboardingView: View {
    let store: LocalLearningStore
    let onFinish: () -> Void

    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @State private var step = 0
    @State private var selectedPreset: PracticePreset = .standard
    @State private var selectedScope: KanaPracticeScope = .hiragana

    private let totalSteps = 3

    var body: some View {
        VStack(spacing: 24) {
            progressDots

            // 矮屏（折叠屏外屏、横屏）或大字号下内容放不下时改为可滚动，避免溢出。
            ViewThatFits(in: .vertical) {
                stepContent
                ScrollView { stepContent }
                    .scrollBounceBehavior(.basedOnSize)
            }
            .frame(maxWidth: .infinity, maxHeight: .infinity)

            primaryButton
        }
        .frame(maxWidth: 560)
        .frame(maxWidth: .infinity)
        .padding(24)
        .background(AppTheme.page.ignoresSafeArea())
    }

    @ViewBuilder
    private var stepContent: some View {
        switch step {
        case 0: welcomeStep
        case 1: presetStep
        default: scopeStep
        }
    }

    private var progressDots: some View {
        HStack(spacing: 8) {
            ForEach(0..<totalSteps, id: \.self) { index in
                Capsule()
                    .fill(index == step ? AppTheme.blue : AppTheme.line)
                    .frame(width: index == step ? 22 : 8, height: 8)
                    .animation(reduceMotion ? nil : .easeInOut(duration: 0.2), value: step)
            }
        }
        .padding(.top, 12)
    }

    // MARK: 步骤 1 —— 欢迎

    private var welcomeStep: some View {
        VStack(spacing: 18) {
            Spacer()
            Text("か")
                .font(.system(size: 96, weight: .bold, design: .rounded))
                .foregroundStyle(AppTheme.blue)
                .frame(width: 160, height: 160)
                .background(AppTheme.panel, in: RoundedRectangle(cornerRadius: 28))
                .overlay(RoundedRectangle(cornerRadius: 28).stroke(AppTheme.line, lineWidth: 1))

            Text("欢迎来到 KanaSwipe")
                .font(.largeTitle.weight(.bold))
                .foregroundStyle(AppTheme.ink)
                .multilineTextAlignment(.center)

            Text("看假名，向正确读音的方向滑动。\n答对绿色、答错红色，系统自动帮你安排复习。")
                .font(.body)
                .foregroundStyle(AppTheme.secondaryInk)
                .multilineTextAlignment(.center)
                .fixedSize(horizontal: false, vertical: true)
            Spacer()
        }
    }

    // MARK: 步骤 2 —— 目标预设

    private var presetStep: some View {
        VStack(alignment: .leading, spacing: 16) {
            stepTitle("选择每日目标", subtitle: "之后都能在设置里随时调整。")

            ForEach(PracticePreset.allCases) { preset in
                selectableRow(
                    title: preset.title,
                    detail: "每日 \(preset.dailyQuestionTarget) 题 · 新学 \(preset.dailyNewCount) 个",
                    isSelected: selectedPreset == preset
                ) {
                    selectedPreset = preset
                }
            }
            Spacer()
        }
    }

    // MARK: 步骤 3 —— 练习范围

    private var scopeStep: some View {
        VStack(alignment: .leading, spacing: 16) {
            stepTitle("先从哪套假名开始", subtitle: "新手推荐先学平假名。")

            ForEach(KanaPracticeScope.allCases) { scope in
                selectableRow(
                    title: scope.title,
                    detail: scope.subtitle,
                    isSelected: selectedScope == scope
                ) {
                    selectedScope = scope
                }
            }
            Spacer()
        }
    }

    private func stepTitle(_ title: String, subtitle: String) -> some View {
        VStack(alignment: .leading, spacing: 6) {
            Text(title)
                .font(.title.weight(.bold))
                .foregroundStyle(AppTheme.ink)
            Text(subtitle)
                .font(.subheadline)
                .foregroundStyle(AppTheme.secondaryInk)
        }
        .padding(.top, 8)
    }

    private func selectableRow(title: String, detail: String, isSelected: Bool, action: @escaping () -> Void) -> some View {
        Button(action: action) {
            HStack(spacing: 12) {
                VStack(alignment: .leading, spacing: 4) {
                    Text(title)
                        .font(.headline)
                        .foregroundStyle(AppTheme.ink)
                    Text(detail)
                        .font(.subheadline)
                        .foregroundStyle(AppTheme.secondaryInk)
                }
                Spacer()
                Image(systemName: isSelected ? "checkmark.circle.fill" : "circle")
                    .font(.title3)
                    .foregroundStyle(isSelected ? AppTheme.blue : AppTheme.secondaryInk.opacity(0.5))
            }
            .padding(16)
            .background(AppTheme.panel, in: RoundedRectangle(cornerRadius: 12))
            .overlay(
                RoundedRectangle(cornerRadius: 12)
                    .stroke(isSelected ? AppTheme.blue : AppTheme.line, lineWidth: isSelected ? 2 : 1)
            )
        }
        .buttonStyle(.plain)
        // 选中状态除边框颜色/图标外，让 VoiceOver 也能读出（PDM §13.4 非单一颜色传达）。
        .accessibilityAddTraits(isSelected ? .isSelected : [])
    }

    private var primaryButton: some View {
        Button {
            advance()
        } label: {
            PrimaryActionButton(
                title: step < totalSteps - 1 ? "下一步" : "开始练习",
                systemImage: step < totalSteps - 1 ? "arrow.right" : "play.fill",
                tint: AppTheme.blue
            )
        }
        .buttonStyle(.plain)
    }

    private func advance() {
        if step < totalSteps - 1 {
            withAnimation(reduceMotion ? nil : .easeInOut(duration: 0.2)) { step += 1 }
        } else {
            finish()
        }
    }

    private func finish() {
        store.settings.apply(selectedPreset)
        store.settings.scope = selectedScope
        onFinish()
    }
}

//
//  ContentView.swift
//  Remember-Japanese
//
//  Created by Qingdong Gong on 6/15/26.
//

import SwiftUI

struct ContentView: View {
    @StateObject private var store = LocalLearningStore()
    @AppStorage(AppStorageKeys.hasCompletedOnboarding) private var hasCompletedOnboarding = false
    @State private var showOnboarding = false

    private let kanaModule = KanaBasicModule()
    private let moduleRegistry = ModuleRegistry()

    var body: some View {
        // 每个 Tab 自带 NavigationStack：标题与工具栏归属各自的栈；
        // regular 宽度（折叠屏内屏 / iPad）下 Tab 栏自适应为顶部栏 / 侧边栏。
        TabView {
            Tab("首页", systemImage: "house.fill") {
                tabStack { HomeView(module: kanaModule) }
            }

            Tab("假名表", systemImage: "square.grid.3x3.fill") {
                tabStack { KanaChartView(module: kanaModule) }
            }

            Tab("错题", systemImage: "exclamationmark.circle.fill") {
                tabStack { MistakeBookView(module: kanaModule) }
            }

            Tab("设置", systemImage: "gearshape.fill") {
                tabStack { SettingsView() }
            }
        }
        .tabViewStyle(.sidebarAdaptable)
        .tint(AppTheme.ink)
        .environmentObject(store)
        .fullScreenCover(isPresented: $showOnboarding) {
            OnboardingView(store: store) {
                hasCompletedOnboarding = true
                showOnboarding = false
            }
        }
        .task {
            // 老用户（已有学习数据）不再显示引导，避免打扰既有用户（PDM §6.2）。
            if hasCompletedOnboarding {
                showOnboarding = false
            } else if store.hasLearningData {
                hasCompletedOnboarding = true
            } else {
                showOnboarding = true
            }
        }
        .onChange(of: hasCompletedOnboarding) { _, completed in
            // 设置里“重置新手引导”会把它置为 false，这里实时重新弹出。
            if !completed { showOnboarding = true }
        }
    }

    private func tabStack<Root: View>(@ViewBuilder root: () -> Root) -> some View {
        NavigationStack {
            root()
                .navigationDestination(for: AppRoute.self) { route in
                    destination(for: route)
                }
        }
    }

    @ViewBuilder
    private func destination(for route: AppRoute) -> some View {
        switch route {
        case .practice(let moduleId, let sessionType):
            if moduleId == kanaModule.id {
                PracticeView(module: kanaModule, store: store, sessionType: sessionType)
                    // 练习是沉浸式流程：隐藏 Tab 栏，避免误触切走。
                    .toolbarVisibility(.hidden, for: .tabBar)
            } else {
                comingSoon
            }
        case .mistakeBook:
            MistakeBookView(module: kanaModule)
        case .settings:
            SettingsView()
        case .home:
            HomeView(module: kanaModule)
        case .moduleCenter:
            ModuleCenterView(registry: moduleRegistry)
        case .stats:
            StatsView(module: kanaModule)
        // 预留路由（PDM §10.11），对应页面尚未开放，明确提示而不是静默跳回首页。
        case .moduleDetail, .sessionSummary:
            comingSoon
        }
    }

    private var comingSoon: some View {
        EmptyStateView(
            systemImage: "hammer.fill",
            title: "即将推出",
            message: "这个模块还在路线图上，敬请期待。"
        )
        .padding(18)
        .frame(maxHeight: .infinity)
        .background(AppTheme.page.ignoresSafeArea())
    }
}

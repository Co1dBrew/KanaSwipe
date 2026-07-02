//
//  ContentView.swift
//  Remember-Japanese
//
//  Created by Qingdong Gong on 6/15/26.
//

import SwiftUI

struct ContentView: View {
    @StateObject private var store = LocalLearningStore()
    @State private var path: [AppRoute] = []
    @AppStorage(AppStorageKeys.hasCompletedOnboarding) private var hasCompletedOnboarding = false
    @State private var showOnboarding = false

    private let kanaModule = KanaBasicModule()
    private let moduleRegistry = ModuleRegistry()

    var body: some View {
        NavigationStack(path: $path) {
            TabView {
                HomeView(module: kanaModule)
                    .tabItem {
                        Label("首页", systemImage: "house.fill")
                    }

                KanaChartView(module: kanaModule)
                    .tabItem {
                        Label("假名表", systemImage: "square.grid.3x3.fill")
                    }

                MistakeBookView(module: kanaModule)
                    .tabItem {
                        Label("错题", systemImage: "exclamationmark.circle.fill")
                    }

                SettingsView()
                    .tabItem {
                        Label("设置", systemImage: "gearshape.fill")
                    }
            }
            .tint(AppTheme.ink)
            .navigationDestination(for: AppRoute.self) { route in
                destination(for: route)
            }
        }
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

    @ViewBuilder
    private func destination(for route: AppRoute) -> some View {
        switch route {
        case .practice(let moduleId, let sessionType):
            if moduleId == kanaModule.id {
                PracticeView(module: kanaModule, store: store, sessionType: sessionType)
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

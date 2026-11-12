# KanaSwipe 迭代开发日志

> 承接 v1.2 MVP，按 PDM 优先级持续推进。每轮记录：选择的任务、改动文件、行为、测试、验证、文档一致性、下一轮计划。
> 以**实际代码**为准；发现与 PDM 不一致时在“文档一致性”中标注并同步。

测试运行方式：
```
xcodebuild test -project Remember-Japanese.xcodeproj -scheme Remember-Japanese \
  -destination 'platform=iOS Simulator,name=iPhone 17'
```

---

## Round 1 — 测试基建 + 依赖注入（优先级 1）

**为什么先做**：项目此前零测试，后续每个功能都需要可回归的安全网；先补测试与 DI 能提高之后所有迭代的安全性。

**改动文件**
- 新增测试 target `Remember-JapaneseTests`（手工编辑 `project.pbxproj`，objectVersion 77 同步文件夹组 + 宿主单元测试 bundle）＋共享 scheme（`xcshareddata/xcschemes/Remember-Japanese.xcscheme`）。
- `Core/Utilities/DelayScheduler.swift`（新增）：`DelayedActionScheduling` 协议 + `MainQueueDelayScheduler`。
- `Features/Practice/PracticeViewModel.swift`：`init` 增加可注入 `scheduler: ReviewScheduler`、`dateProvider: DateProviding`、`advanceScheduler: DelayedActionScheduling`（都有生产默认值，调用点不变）；自动进入改用注入的调度器。
- 测试：`SmokeTests`、`SimpleReviewSchedulerTests`、`KanaBasicModuleTests`、`StatsServiceTests`、`SettingsPersistenceTests`、`PracticeViewModelTests`、`TestSupport`。

**实现行为**
- `ReviewScheduler` / 时钟 / 自动进入调度器均可注入（验收 D4），生产行为不变。
- 34 个单元测试覆盖：等级制升降级与间隔、混淆记录、平均反应时间加权、干扰项去重（92 假名全覆盖）、方向均衡极差 ≤1、错题池筛选、统计已掌握/错题互斥、跨假名类型分母不泄漏（92/46）、连续天数、设置持久化与容错解码、预设应用、进度分母稳定、错题回收。

**验证**：`xcodebuild test` → 34 passed，执行 0.45s。

**修复的回归/隐患**
- 发现并修复测试挂起：`PracticeViewModel` 用真实 `DispatchQueue.main.asyncAfter` 自动进入，未推进的测试会让 `xcodebuild test` 卡住（单测 702s）。改为注入 `ManualDelayScheduler`（不排真实队列）后降到毫秒级。

---

## Round 2 — 新手引导（优先级 2）+ 极速模式（优先级 3）

**为什么**：两者都属于“首轮体验与练习模式完善”，用户可感知价值高，且都能补纯逻辑测试。

**改动文件**
- `Features/Onboarding/OnboardingView.swift`（新增）：三步引导（欢迎 → 目标预设 → 练习范围），默认标准 + 平假名。
- `ContentView.swift`：`@AppStorage("hasCompletedOnboarding")` + `fullScreenCover`；老用户（`store.hasLearningData` 为真）自动跳过；设置里重置可实时重新弹出。
- `Core/Services/LocalLearningStore.swift`：新增 `hasLearningData`。
- `Core/Models/LearningModels.swift`：`PracticeSettings.speedTimeLimit`（默认 3，含 CodingKeys 与容错解码）；`SessionSummary.timeoutCount`。
- `Features/Practice/PracticeViewModel.swift`：抽出 `record()`/`presentFeedback()`；新增 `submitTimeout()`、`isSpeedMode`、`speedTimeLimit`；极速模式快节奏（对 0.15s/错 0.5s）、忽略“错误后暂停”、不做错题回收。
- `Features/Practice/PracticeView.swift`：极速倒计时进度条 + 按题 `.task` 触发超时判错（Reduce Motion 下不做条形动画但仍会超时）。
- `Features/Practice/SessionSummaryView.swift`：极速会话展示“超时”指标。
- `Features/Home/HomeView.swift`：新增“极速模式”入口。
- `Features/Settings/SettingsView.swift`：新增“极速模式”限时设置（2–5 秒）与“重新查看新手引导”。
- `Core/Utilities/SpeechManager.swift`：`synthesizer`/`japaneseVoice` 惰性化（见下方回归修复）。

**实现行为**
- 首次启动展示三步引导，完成后写入设置并进入首页突出“开始今日练习”；老用户不打扰；设置可重置引导。
- 极速模式：每题限时（默认 3s，可设 2–5s），超时自动判错（记为无方向的错题）、答对立即下一题、答错不长暂停、结果页展示超时数；不影响普通练习 0.32s/0.9s 节奏。

**新增/更新测试**（+7，共 41）
- 极速：`isSpeedMode` 与题量、超时判错并计入 `timeoutCount`（无方向）、极速不回收（即使开启）、非极速忽略 `submitTimeout`。
- 设置：`speedTimeLimit` 默认 3、持久化、容错解码回退；`hasLearningData` 翻转。

**验证**：`xcodebuild test` → 41 passed。

**修复的回归/隐患**
- `SpeechManager.shared` 单例初始化会构造 `AVSpeechSynthesizer` 与 `AVSpeechSynthesisVoice(language:)`，模拟器首次构造极慢（首个练习测试 65s），且在“朗读关闭”时也被触发。改为惰性属性：关闭朗读时根本不构造，App 启动/访问单例也不再付费。

**文档一致性**
- PDM §26.1 将“极速模式限时”“新用户引导”标注为 ⏸ 推迟——现已实现，应更新为 ✅（见 §26 更新）。
- PDM §5.4 称极速模式“架构预留”，现已落地限时/超时判错/结果统计。

---

## Round 3 — Feature Flag + 模块注册表 + Module Center（优先级 4）

**为什么**：接入第二个模块前的前置基建（PDM §26.5），让模块显隐数据驱动、不硬编码。

**改动文件**
- `Core/Services/FeatureFlags.swift`（新增）：dict 式开关，`.default`（仅 kana_basic 开），`decode`/`load` 带回退。
- `Core/Services/ModuleRegistry.swift`（新增）：`ModuleDescriptor` + 目录（5 个模块），enabled 由 flag 解析；`allModules`/`enabledModules`。
- `Features/ModuleCenter/ModuleCenterView.swift`（新增）：数据驱动列表，开放模块可进入、未开放显示“即将推出”。
- `ContentView.swift`：`.moduleCenter` 路由接入真实页面 + 注册表实例。
- `Features/Home/HomeView.swift`：工具栏“模块中心”入口。

**测试**（+8，共 49）：FeatureFlags 默认/未知键/解码/回退；ModuleRegistry 目录完整、enabled 由 flag 驱动、未开放仍在目录、descriptor 查找。

**验证**：`xcodebuild test` → 49 passed。

---

## Round 4 — 内容包 JSON 加载（优先级 5）

**为什么**：把硬编码内容迁到本地内容包，为远程内容/多模块铺路（PDM §10.9）；保持 item_id 不变。

**改动文件**
- `Resources/ContentPacks/kana_basic_{items,manifest,confusion}.json`（新增；items 由脚本按既有结构生成，id/metadata/tags 完全一致）。
- `Core/Services/ContentPackLoader.swift`（新增）：`ContentPackManifest`/`ConfusionGroup` 模型 + `ContentPackLoader`（items/manifest/confusion）+ `ContentService`（优先内容包，失败回退）。
- `Modules/KanaBasic/KanaBasicModule.swift`：`init` 改为 `ContentService.items(...)`，新增 `builtInItems()` 兜底。

**测试**（+7，共 56）：bundle 加载 92 项、id 与内置兜底一致（迁移不破坏进度）、metadata 保留、manifest/confusion 解码、无包时回退、缺失模块返回 nil。**同时验证 JSON 确实打进 App bundle（同步文件夹组自动纳入资源）。**

**验证**：`xcodebuild test` → 56 passed。

---

## Round 5 — 浊音/半浊音/拗音内容 + 自由练习子范围（优先级 6）

**为什么**：扩充五十音之外的字符集，并让用户按需选择练习范围；默认仅清音，避免压垮新用户（PDM §5.2 / §18.5）。

**改动文件**
- `Resources/ContentPacks/kana_basic_items.json`：扩到 **208** 项（清音 92 + 浊音 40 + 半浊音 10 + 拗音 66），带分组 tag；ぢ/づ 用 di/du 作唯一 id（显示读音仍 ji/zu，PDM §8.4）。
- `Core/Models/LearningModels.swift`：新增 `KanaGroup`（seion/dakuon/handakuon/youon）；`PracticeSettings.kanaGroups`（默认 `[.seion]`，Codable + 容错解码，空集回退清音）。
- `Modules/KanaBasic/KanaBasicModule.swift`：`selectableItems(scope:groups:)` 联合筛选；`generateQuestions`/`makeRecycleQuestion`/默认干扰池随之更新。内置兜底仍为清音 92（安全子集）。
- `Features/Settings/SettingsView.swift`：新增“练习字符范围”分组开关（至少保留一个）。
- `Features/Home/HomeView.swift`、`Features/KanaChart/KanaChartView.swift`：按 `settings.kanaGroups` 筛选，统计分母/图表与练习范围一致。

**测试**（共 60）：分组计数（清音 46/浊音 20/半浊音 5/拗音 33、四组合计 104）、仅浊音时只生成浊音题、`kanaGroups` 默认/持久化/空集回退。既有 46/92 断言改为按分组显式断言。

**文档一致性**
- 迁移后 `loadItems()` 从 92 → 208；相关测试断言已同步。
- 内置兜底与内容包不再完全等长（兜底=清音安全子集），id 稳定性测试改为“兜底 ⊆ 内容包且 id 一致”。

---

## Round 6 — 易混淆专项（优先级 7）

**为什么**：把最易混淆的假名单独成练，干扰项正是那几个混淆项，比随机练更有针对性（PDM §15.4）。

**改动文件**
- `Resources/ContentPacks/kana_basic_confusion.json`：シ/ツ/ソ/ン 合并为一组；含 し/ち/つ、さ/き、ぬ/め、ね/れ/わ、ク/ケ。
- `Core/Models/LearningModels.swift`：`SessionType.confusion`（"易混淆专项"）。
- `Modules/KanaBasic/KanaBasicModule.swift`：init 加载混淆组并建“同组兄弟”映射；`confusionDrillItems(scope:)`、`confusionSiblingReadings(for:)`；`generateQuestions`/`selectItems` 增加 `.confusion` 分支；干扰项支持 `priorityReadings`（同组兄弟优先），仍保证 3 个唯一项。
- `Features/MistakeBook/MistakeBookView.swift`：新增“易混淆专项”入口（始终可练，基于预设组）。

**测试**（+5，共 67）：片假名专项含 シ/ツ/ソ/ン 且全为片假名；平假名专项含 し/ち/つ；专项题目只来自混淆池；シ 题的四个选项正是 shi/tsu/so/n；所有专项题 4 个唯一选项。

**验证**：`xcodebuild test` → 全绿（见下）。

**文档一致性**：PDM §26.1“易混淆专项”行更新为 ✅。

---

## Round 7 — 独立统计页（优先级 8）

**为什么**：首页小卡片之外，提供可按维度分析的统计（PDM §10.14）。

**改动文件**
- `Core/Services/StatsQueries.swift`（新增）：`StatsRange`、`DayTrendPoint`、`ConfusionStat`、`RangeSummary` + `rangeAttempts`/`rangeSummary`/`weeklyTrend`/`topConfusions`（全部按 module_id，经 sessionId→sessionType 关联支持按模式过滤）。
- `Features/Stats/StatsView.swift`（新增）：时间范围 + 练习模式过滤；题数/正确率/平均反应 + 连续天数/已掌握/错题；7 天柱状趋势；高频混淆列表。
- `ContentView.swift`：`.stats` 路由接入；`Features/Home/HomeView.swift`：工具栏“学习统计”入口。

**测试**（+5，共 72）：时间范围过滤（7天/全部）、按极速模式过滤、7 天趋势计数、高频混淆排序、跨模块隔离（不重现 92/46）。

**验证**：`xcodebuild test` → 72 passed。

---

## Round 8 — 无障碍与体验升级（优先级 9）

**为什么**：满足 PDM §13.4 无障碍验收（非颜色提示）、补齐提示音、复核 Reduce Motion。

**改动文件**
- `Core/Models/LearningModels.swift`：`MasteryStatus.systemImage`（每状态独立 SF Symbol）。
- `Features/KanaChart/KanaChartView.swift`：每格左上角状态图标 + 图例改为图标+文字（非仅颜色）。
- `Core/Utilities/SoundManager.swift`（新增）：系统音提示（AudioToolbox，无需音频资源），由“音效”开关控制；接入 `PracticeViewModel.presentFeedback`。
- `Features/Settings/SettingsView.swift`：新增“音效”开关（`soundEnabled` 真正生效）。
- `Features/Onboarding/OnboardingView.swift`：动画随 Reduce Motion 关闭。

**测试**（+4，共 76）：四状态图标互异且非空；未学习/已掌握（优先于易错）/易错状态判定与图标。

**验证**：`xcodebuild test` → 全绿（见下）。

**文档一致性**：PDM §26.1 声音反馈行、§26.6 假名表非颜色提示行更新为 ✅。

---

## Round 9 — 构建/测试/工程配置完整性审计（稳定化阶段）

**审计主题**：project.pbxproj 正确性、共享 scheme、target 归属、资源打包、Debug/Release 一致性。

**基线**（先于任何改动，clean 全量）
- 命令：`xcodebuild clean test -project Remember-Japanese.xcodeproj -scheme Remember-Japanese -destination 'platform=iOS Simulator,name=iPhone 17'`
- 结果：CLEAN + TEST SUCCEEDED，**76 tests / 0 failures / 0.42s 执行**。
- 说明：Round 8 的验证运行此前被中断，本次 clean 基线补上了 R8 的验证（R8 改动全部通过）。

**确认的问题与修复**
1. **PDM 内部文档被打进产品包**：`KanaSwipe_iOS_PDM_Extensible_CN.md` 位于同步根组 `Remember-Japanese/` 内，被自动作为资源打进 Debug 与 Release 的 .app（在两个 bundle 中均实测确认，65KB）。修复：`git mv` 至仓库根目录（与 DEV_PROGRESS.md 同级）。
2. **5 条 Swift 6 并发警告（MainActor 默认隔离下的迁移隐患）**：
   - `PracticeViewModel` 三个注入参数的默认值（`SimpleReviewScheduler()` 等）在 `StateObject(wrappedValue:)` 的 nonisolated autoclosure 中求值 → 改为 `nil` 默认 + init 体内 `??` 求值（API 兼容，测试不受影响）。
   - `ContentService.items(fallback:)` 参数类型为 nonisolated 函数类型，传入 MainActor 的 `builtInItems` 产生警告 → 参数标注 `@MainActor`，两处调用点改闭包字面量（未应用方法引用的隔离转换仍会告警，闭包可正确采纳参数隔离）。
3. **缺 `.gitignore`**：`.DS_Store`、`xcuserdata/` 有误提交风险 → 新增标准 .gitignore。

**检查过、无问题的项**
- pbxproj：plutil lint 通过；无重复对象定义；无 membership exception；scheme 的 BlueprintIdentifier 与两个 target id 一致；`xcodebuild -list` 正常列出双 target。
- 资源打包：3 个内容包 JSON 在 Debug/Release .app 内均实测存在。
- 测试隔离：TestSupport/Fixture 仅在测试 target（同步组按文件夹划分，无 exception）；Release .app 无 PlugIns（测试 bundle 不随产品分发）。
- Release 构建：BUILD SUCCEEDED（Debug/Release 双配置均可编译）。
- 未检查项（诚实声明）：真机构建、Archive/签名流程、App Store 校验。

**验证**：修复后全量 `xcodebuild test` → 76 passed、0 并发警告、md 不再进 bundle（见 R9 final log）。

---

## Round 10 — PracticeViewModel 生命周期/计时器/状态机审计（稳定化阶段）

**审计主题**：提交锁、自动进入调度、极速超时任务、取消语义、重复提交、回收队列、进度分母。

**基线**：R9 final 全量运行（76 passed / 0.31s / 0 warnings，紧邻本轮开始）。

**确认的问题与修复**
1. **极速超时污染混淆表（正确性缺陷）**：`submitTimeout` 的 `selectedAnswer` 为空串，`SimpleReviewScheduler` 无条件写入 `confusionMap[""]`。下游三处放大：`makeDistractors` 会把空串当最高优先级干扰项（练习页出现**空白选项**）、统计页“常被读成 〈空〉”、错题本徽标 “ x1”。
   修复（源头 + 三处消费端防御历史脏数据）：
   - `SimpleReviewScheduler`：仅当 `selectedAnswer` 非空才记混淆。
   - `KanaBasicModule.makeDistractors` / `StatsQueries.topConfusions` / `MistakeBookView.confusionBadges`：过滤空键。

**检查过、无问题的项（含新增回归测试固化）**
- 同题重复提交：`isLocked` 拦截 ✅（新增测试）。
- 作答后超时晚到：`isLocked` + `.task(id: questionId)` 取消双保险；每题（含同一假名重复出现）都有独立 UUID，计时器必然重置 ✅（新增 VM 级测试）。
- 自动进入 vs 手动“继续”竞态：`advance()` 取消挂起任务；两者都在 MainActor 串行 ✅（新增重复 continue 幂等测试）。
- 极速不回收 / 普通回收插到 currentIndex+4..6、上限 announcedTotal+12、永不插到当前题之前 ✅。
- `restart()` 完整重置（含 pendingAdvance/leveledUp/sessionAttempts）✅。
- summary 计数口径（correct/wrong/timeout=无方向错题）一致 ✅。

**可疑但未改**：错题模式在零错题时回退为普通题池（`selectItems` fall-through）——看起来是有意的兜底（入口在 UI 侧对零错题也可达），非缺陷；如需改为空态页可另行决策。

**新增/更新测试**（+6，共 82）：调度器超时不写混淆表；模块空键脏数据下选项标签永不为空；VM 双提交、作答后超时、双continue、极速超时落库无空键。

**验证**：全量 `xcodebuild test` → 见下轮基线（82 passed）。

---

## Round 11 — 内容包与假名身份审计（稳定化阶段）

**基线**：R10（82 passed / 0.36s）。

**结论：未发现内容缺陷**（静态 jq 校验 + 新增 7 项测试全绿），本轮价值是把内容契约固化为回归测试：
- 208 项 id 唯一、moduleId/itemType/必填字段/contentVersion/kanaType tag↔metadata↔id 前缀三方一致、每项恰好一个分组 tag、平片对照 metadata 齐全、拗音双字符。
- scope×分组全组合筛选纯度（不越界）。
- **ji/zu（じ/ぢ、ず/づ）是全内容包唯一的重复读音**：同题选项标签唯一性在浊音池上按 4 项×20 次生成验证（PDM §8.4）。
- 混淆组（含合并后的 シ/ツ/ソ/ン 四元组）：id 全部可解析、每组 ≥2 成员；三种 scope 的专项题恒为 4 个非空唯一选项。
- 兜底与内容包：id/读音/显示文本三方一致（防止内容漂移破坏用户进度）。

**改动**：仅新增 `ContentValidationTests.swift`（+7，共 89）。验证：89 passed / 0.37s。

---

## Round 12 — 设置持久化与即时生效审计（稳定化阶段）

**基线**：R11（89 passed）。

**确认的问题与修复**
- **单字段损坏会重置整份设置**：`PracticeSettings.init(from:)` 逐字段用 `try`（非 `try?`），任何字段值损坏（类型不符、App 降级遇到未来枚举值）抛错 → store 层 `try?` 把全部设置打回默认。修复：12 个字段全部改 `(try? ...) ?? 默认`，单字段损坏只回退该字段。

**检查过、无问题**：新会话即时读取最新设置（新增测试）；`apply(preset)` 不触碰 scope/kanaGroups；重置引导不清学习数据；空分组回退清音；危险数值均有运行时 `max` 守卫。
**可疑未改**：`speedTimeLimit` 无上界钳制（仅损坏数据可触发，UI 限 2–5）；引导跳过逻辑在 View 层，列手动清单。

**测试**（+3，共 92）。验证：92 passed / 0.37s。

---

## Round 13 — 统计正确性审计（稳定化阶段）

**基线**：R12（92 passed）。

**确认的问题与修复**
- `StatsService.snapshot`/`streakDays` 硬编码 `Date()`，午夜日界不可确定性测试（与可注入 `now` 的 StatsQueries 口径不一）。修复：增加 `now` 参数（默认 `Date()`，调用方零改动）。

**检查过、无问题（新增测试固化）**：空态全零不崩溃；00:00:00 整点归今天、前一秒归昨天；周窗口 cutoff 整点含/前一秒不含；超时题按限时时长计入平均反应；mastered/mistake 互斥与跨模块隔离（既有）。

**测试**（+4，共 96）。验证：96 passed / 0.39s。

---

## Round 14 — 无障碍与 UI 语义审计（稳定化阶段）

**基线**：R13（96 passed）。

**确认的问题与修复**
1. **深色模式“继续”按钮白字白底**：`.white` 文字叠 `AppTheme.ink` 背景，深色模式 ink≈白 → 不可读。改用 `AppTheme.page`（浅≈白/深≈黑，与 ink 恒对比），同时高度 38→44pt 满足命中目标。
2. **PrimaryActionButton 固定白字**：深色模式 tint 为提亮变体，白字对比不足。同样改 `AppTheme.page`。
3. **新增对比度回归测试暴露既有主题缺陷**：page(≈白) on amber=1.94 / mint=2.82（浅色模式）不达标——经 grep 核实两色从未用作按钮背景（仅图标/指标前景），将契约修正为“实际使用的四种按钮 tint（ink/blue/coral/violet）双模式 ≥3.0”，并用反向锚定测试把“amber/mint 不得作按钮背景”固化为约定。
4. 设置页预设按钮、引导选择行补 `.isSelected` trait 与完整 accessibilityLabel（选中态不只靠颜色/图标）。

**检查过、无问题**：练习页方向选项/假名卡/极速倒计时的 VoiceOver 标签与对错 value；假名表状态图标+图例（非颜色）；Reduce Motion 全覆盖（练习/引导/极速条）；音频/触感不在 View 层调用。
**手动清单（无法单测）**：VoiceOver 实读顺序、Dynamic Type 特大号布局、真机触感。

**测试**：新增 `ThemeContrastTests`（解析动态色双模式、WCAG 对比度断言，+5，共 101）。

---

## Round 15 — 架构债审计（稳定化阶段）

**基线**：与 R14 合并验证。

**修复**：`hasCompletedOnboarding` 的 `@AppStorage` 字符串键在 2 个 View 重复 → 集中到 `AppStorageKeys`（零迁移）。

**技术债清单（按风险排序，均为有意接受、暂不修）**
1. 【中】`LearningModule` 协议仍为同步非 throwing、无 `makeReviewPlan`——接入远程内容包前的技术债（PDM §26.5 已记录）。
2. 【中】UserDefaults 存 attempts 无限增长——P10 存储迁移仍在待办（Repository 抽象 → SwiftData）。
3. 【低】Home/Stats/KanaChart/MistakeBook 持有具体 `KanaBasicModule`（需要 kana 专有的 scope/分组 API）；练习主链路已依赖 `any LearningModule`（PDM D2/D3 关键路径达标）。第二模块接入时再抽象，避免过早泛化。
4. 【低】`ModuleCenterView` 按 module id switch 颜色——未知模块安全降级为灰色；如登记新模块需补一行。
5. 【低】`speedTimeLimit` 无上界钳制（仅损坏数据可触发）。

**检查过、无问题**：`"kana_basic"` 硬编码仅存在于模块/注册表/一处展示色映射；UserDefaults 访问全部收敛在 store + AppStorage 键；音频/触感/朗读只在 ViewModel；模块中心/路由对未知 moduleId 均有安全回退。

---

## Round 16 — 性能与确定性审计（稳定化阶段）

**基线**：R14+15 合并验证（101 passed / 0.40s）。

**检查过、无问题**
- **无 flake**：`-test-iterations 3` 全套 3 次迭代 = 303 次执行 0 失败，总执行 1.2s，时序稳定。
- 内容解码频率：`KanaBasicModule`（含 86KB JSON 解码）生产环境仅在 `ContentView` 构造一次；测试内 8 处构造合计开销可忽略。
- 重初始化：`SpeechManager` 重资源保持惰性（R2 修复仍有效）；`SoundManager`/`HapticsManager` 关闭时零框架初始化；View 层无音频/触感调用。
- 测试随机性：方向均衡（极差 ≤1）、回收避向（counts 为空时算法保证必然避开）、ji/zu 去重均为算法确定性，非统计侥幸。

**可疑但未改（登记）**
- 首页 `stats` 计算属性每次 body 求值都重算 snapshot（练习页压栈时仍会随 store 变化触发）——MVP 数据量为毫秒级，与 `@Observable` 迁移一并处理（PDM §26.6 已列）。
- `Fixture.inMemoryStore()` 的 UUID suite 会在模拟器容器中留下 plist 残留（UserDefaults 无真正内存模式）——仅测试环境卫生问题。

**改动**：无生产代码改动（审计通过）。

---

## Round 17 — P10 第一步：Repository 协议抽象

**目标**：业务层与 UserDefaults 解耦，为 SwiftData 迁移划定边界；行为零变化。

**改动文件**
- `Core/Services/Persistence/LearningPersistence.swift`（新增）：`LearningSnapshot`、`SettingsPersisting`、`LearningDataPersisting`（增量写接口：load/replaceAll/appendAttempt/upsertProgress/appendSession）、`LearningDataMigrator`（目标为空且源有数据才迁移；源保留作备份；幂等）。
- `Core/Services/Persistence/UserDefaultsPersistence.swift`（新增）：原 store 的持久化逻辑原样搬入（沿用既有键，用户数据零迁移）；旧单键迁移改为与调用顺序无关（load() 先行时会把旧设置一并补写新键）。增量接口在内存镜像上整体回写——与旧行为一致。
- `Core/Services/LocalLearningStore.swift`（重写为门面）：`init(settingsPersistence:dataPersistence:)` 依赖注入主初始化器 + `init(userDefaults:)` 便捷入口；对外 API/@Published 全部不变，全部消费方零改动。
  - 行为微调（改进）：不再每次启动整体重写学习数据 blob（仅首启写 fresh 快照保证 userId 稳定）；设置回写保留。

**测试**（+6，共 107）：**旧单键迁移此前从无测试**，本轮补上（userId/设置保留、旧键清理、重开生效、容错补默认值）；调用顺序无关性；增量写回读（upsert 覆盖不追加）；迁移器三态（迁移成功且源保留 / 目标已有数据不覆盖 / 空源不动作）。

**验证**：107 passed / 0.50s / 0 警告。

---

## Round 18 — P10 第二步：SwiftData 后端 + 一次性迁移 + CI

**改动文件**
- `Core/Services/Persistence/SwiftDataPersistence.swift`（新增）：`SDUserRecord/SDAttemptRecord/SDProgressRecord/SDSessionRecord`（@Model，逐字段列映射，枚举存 rawValue，confusionMap/settingsSnapshot 存 JSON 列，id 唯一约束）+ `SwiftDataPersistence`（**真增量写入**：insert 单条 + save，upsert 为删旧插新；load 按 createdAt/startedAt 排序还原追加序；无用户行=空后端）。
- `Core/Services/LocalLearningStore.swift`：新增生产入口 `init()`——学习数据走 SwiftData（磁盘容器 `KanaSwipeLearningData.store`），设置仍留 UserDefaults；首启 `LearningDataMigrator` 从 UserDefaults 一次性迁移（**源数据保留作回滚备份**）；SwiftData 容器创建失败时整体回退 UserDefaults。`init(userDefaults:)` 去掉默认值避免歧义（ContentView 的 `LocalLearningStore()` 自动落到生产入口，源码零改动）。
- CI：`Scripts/test.sh`（本地/CI 共用入口，默认 `-test-iterations 3`，可用 `TEST_ITERATIONS=1` 快跑）+ `.github/workflows/ci.yml`（macos runner；**注**：需 Xcode 26.6/iOS 26 模拟器镜像，托管 runner 不满足时需 self-hosted，workflow 未在托管 runner 上实测）。

**修复的问题（本轮自产自销）**
- 2 条 Swift 6 警告：@Model 宏使自定义转换成员处于 nonisolated 上下文，`PracticeSettings` 的 MainActor Codable 一致性在其中使用告警 → `SDSessionRecord` 的 `init(_:)`/`domain` 标注 `@MainActor`。

**排查确认（非问题）**
- 测试宿主启动时 CoreData 打印 "Failed to stat path / Sandbox access to file-write-create denied"：为**首次建库前 stat 不存在文件的已知噪声日志**；实测 store 文件（110KB+WAL/SHM）成功创建于 App 容器 Application Support，生产路径确认运行在 SwiftData 上。

**解决的核心风险**（PDM §11.1 / §26.6）：UserDefaults blob 方案下每答一题全量重编码所有 attempts 的体积/内存风险——SwiftData 后端为每题一次单条 insert。

**测试**（+6，共 113）：空后端语义；富对象全字段往返（方向枚举/可选日期/混淆表/设置快照）；增量写 + upsert 不重复；追加序还原；**UserDefaults→SwiftData 端到端迁移**（userId 不变、数据等值、源保留、幂等不重复）；store 走 SwiftData 后端的重启加载路径（userId 跨启动稳定）。

**验证**：`bash Scripts/test.sh`（3 次迭代）→ **339 次执行（113×3）/ 0 失败 / 执行 1.6s / 0 警告**。脚本本身即最终验证入口，CI 跑法与本地一致。

---

## Round 19 — 用户反馈修复（实测三问题）

**问题与根因**
1. **达到每日题量不自动结束 / 中途退出无总结**：错题回收把附加题插在宣告题量之后延长会话；今日累计达标也不会切断；退出按钮直接 `dismiss()` 丢弃本次记录。
2. **双返回按钮冗余**：练习页同时存在系统返回（左上）与自定义 ✕（右上）。
3. **深色模式设置页开关白上白**：`ContentView` 的 `.tint(AppTheme.ink)` 级联进设置页，深色模式 ink≈白 → Toggle 开启态轨道近白 + 白色圆钮无法分辨。

**修复（R19 首版 + R20 用户复审修正）**
- ~~R19 首版曾实现“今日累计达到每日题量即截断会话”~~——用户复审指出方向错误：**回收的错题一道都不能删**，问题本质是“剩余数量不可见”。R20 修正为：
- `PracticeViewModel`：本轮总量 = 宣告题量 + 回收附加题，**全部答完才结算**（每日练习 = 每日剩余题量 + 今日错题）；进度显示改为 `剩余 N 题`（`remainingCount`/`totalCount`），答错插入回收题时剩余数即时 +1，如实反映还要练多少；移除 R19 的 `reachedDailyTarget` 截断与 `dailyCompletedBeforeSession`。保留 `finishEarly()`/`hasAnsweredThisSession`——已作答的中途退出先结算显示总结（取消挂起任务、清反馈）。
- `PracticeView`：`navigationBarBackButtonHidden(true)` + 仅保留左上一个退出按钮（有作答且无总结 → `finishEarly()` 出总结；总结页/未作答 → `dismiss()`），移除右上 ✕；无障碍标签区分“结束练习并查看总结/返回”。
- `SettingsView`：Form 整体 `.tint(AppTheme.blue)` 覆盖级联的 ink（两种外观下开关都清晰）。

**测试**（净 +5，共 118）：每日会话 3 错题 → 6 题全练完才结算（回收题不删、`剩余 3 题` 如实显示）；跨轮累计使宣告题量收缩（每日题量 − 今日已完成）；自由练习不受每日题量约束；中途退出总结含部分作答与 endedAt；未作答退出不产生空总结；回收插入后剩余数 +1 的显示契约。

**文档**：PDM §9.4 实现约定 R19/R20 修订（回收题不删 + 剩余数显示取代固定分母 + 单退出按钮 + 退出先总结），R20 明确取代 R19 的达标截断方案。

**验证**：全量 118 passed / 0 警告（R20 复验），`Scripts/test.sh` 3 次迭代见下。

---

## Round 21 — 折叠屏（iPhone Duo）/ 横屏 / 宽屏适配

**为什么**：外部适配评审指出练习页在 Duo 外屏（矮）会纵向溢出、内屏（宽）会显得很小；iPhone 横屏今天就有同样问题。Duo 点数为按像素 ÷3 的推算值（外屏约 466×678，内屏约 626×890 或 669×951），以模拟器为准。

**改动（按提交）**
1. 练习页（评审 2/3/4/5/10）
   - `Features/Practice/SwipeLayout.swift`（新增）：`SwipeLayout.make(size:)` 纯函数，宽高双约束、不设会溢出的硬下限；卡片上限 250 → 380pt，侧边选项 78 → 110pt，上下选项高度 44–76pt 随高度伸缩；`exitOffset(for:container:)` 按容器尺寸计算飞出距离（原写死 320/420pt）。
   - `SpeedCountdownClock`（同文件）：极速倒计时可暂停；`PracticeView` 读取 `scenePhase`，非 active（退后台 / 切屏）时停表并定格进度条，回来从剩余时间继续。
   - `PracticeView`：compact 高度（iPhone 横屏）改为左右分栏（信息栏在左、滑动区在右）；选项字号随放大倍数升级。
2. 内容页（评审 7/8/9）
   - `SharedUI/Components/ReadableWidth.swift`（新增）：`readableContentWidth()`（640pt 上限并居中），用于首页 / 统计 / 假名表 / 错题本 / 总结 / 模块中心。
   - 首页、总结页指标网格改 `GridItem(.adaptive(minimum: 130))`（手机 2 列、宽屏 4 列）；统计页保持 3 列（每组恰 3 项，有可读宽度上限即可）。
   - 首页快捷按钮：辅助功能大字号下改纵向排列（未用 `ViewThatFits`：它按理想宽度判断，会让 SE 这类窄屏在常规字号下也换行）。
   - 假名表格子改 `.aspectRatio(1, contentMode: .fit)`。
   - 新手引导：`ViewThatFits(in: .vertical)` 放不下时退化为 `ScrollView`，并限制最大宽度 560pt。
3. 导航（评审 6）：`ContentView` 改为每个 Tab 自带 `NavigationStack` + `.tabViewStyle(.sidebarAdaptable)`；练习页隐藏 Tab 栏保持沉浸。
4. 工具链（评审 1）：`Scripts/test.sh` 不再写死 iPhone 17（自动选可用 iPhone 模拟器，装有 Duo 模拟器时额外再跑一遍）；CI 改选 Xcode 27.2 / 27.1。deployment target 仍为 26.5。

**测试**：新增 `SwipeLayoutTests`（SE / iPhone 17 / 横屏 / Duo 外屏 / 内屏 / iPad / 极端尺寸不溢出、大屏放大、上限、飞出距离）与 `SpeedCountdownClockTests`（暂停不扣时、不为负、换题重置），共 9 个用例。

**验证（如实记录）**
- ✅ `xcodebuild build-for-testing`（Xcode 27.2，generic iOS Simulator）通过，0 警告。
- ✅ 布局与时钟纯逻辑在 macOS 上用 `swiftc` 单独编译运行，结果与测试断言一致。
- ✅ 安装 iOS 27.2 模拟器运行时后补跑 `bash Scripts/test.sh`：iPhone 17 与 iPhone Duo 各 127 个用例 × 3 次迭代，0 失败。
- ✅ iPhone Duo 模拟器（外屏，实测 466×678pt，与推算一致）目测：新手引导、首页、练习页竖屏、练习页横屏（左右分栏）均不溢出；练习页 Tab 栏已隐藏。外屏上系统把 Tab 栏和工具栏按钮放在右侧竖栏里，内容区比整屏窄约 100pt。
- ⚠️ 未目测：Duo 内屏（未找到在模拟器里展开的方式）、iPhone 17、iPad 横屏；统计 / 错题本 / 设置页；滑动飞出动画与极速倒计时暂停的实际观感。
- ✅ iPad Air 11-inch 模拟器（竖屏）目测：新手引导、首页（可读宽度居中、指标 4 列）、练习页（卡片 380pt、选项放大、下滑作答正常）、练习结果页、假名表。Tab 栏在 iPad 上显示为顶部栏。
- 🔧 iPad 目测发现并修复两处：
  - 假名表格子没撑满列宽：直接对内容用 `.aspectRatio(1, .fit)` 时，网格不给定高度，格子按内容理想尺寸收缩（约 55pt）。改为用方形 `RoundedRectangle` 撑满列宽、内容 overlay；regular 宽度下假名字号 30 → 44pt。
  - 导航改造后各 Tab 根页面出现两个大标题（导航栏大标题 + 页面自带标题）：首页 / 假名表 / 错题本的导航栏标题改为 inline。
- ⚠️ iPad 遗留观察（未改）：练习页隐藏了 Tab 栏，但左上角仍有系统的侧边栏开关按钮，练习中可以从侧边栏切走。
- 顺带修复：`Scripts/test.sh` 在 `TEST_ITERATIONS=1` 时失败（xcodebuild 不接受 `-test-iterations 1`）。

**待真机 / 模拟器确认**
- 导航改造后：各 Tab 标题 / 工具栏、练习页隐藏 Tab 栏、iPad 上 sidebarAdaptable 的观感。
- 假名详情 `.presentationDetents([.medium])` 在 regular 宽度下是否变成居中表单。
- Duo 展开后是否需要倒置竖屏方向、折痕是否有需避让的安全区（等 Apple 适配指南）。
- 未做：内屏上平 / 片假名并排显示（评审 8 的可选项）。

---

## 待办（后续轮次，按优先级）

> P1–P10 十项优先级任务已全部完成（P9 见 R8/R14，P10 见 R17/R18）。以下为登记在案的后续方向：

- 【中】`LearningModule` 协议 async 化 + `makeReviewPlan`——接入远程内容包前的前置技术债（PDM §26.5）。
- 【中】`@Observable` 迁移 + 首页 snapshot 缓存（PDM §26.6）。
- 【中】今日题目构成严格化（50/30/20 显式名额，PDM §5.1）。
- 【低】学习翻卡模式（§5.5）、第二模块（听音辨假名等，需先过 Feature Flag 灰度）。
- 【低】Home/Stats/KanaChart/MistakeBook 泛化为 `any LearningModule`（第二模块接入时一并做）。
- 【低】UserDefaults 旧学习数据备份的清理策略（SwiftData 稳定运行 1–2 个版本后删除 `kanaSwipe.learningData.v1` 键）。
- 【工程】CI workflow 在实际 runner 上验证（R21 起需 Xcode 27.1+ 及 iOS 模拟器镜像；不满足时用 self-hosted）。
- 【工程】R21 剩余目测：Duo 内屏、iPhone 17、iPad 横屏、统计 / 错题本 / 设置页。
- 【低】iPad 练习页仍显示侧边栏开关（sidebarAdaptable），练习中可切走；考虑练习改为全屏呈现。

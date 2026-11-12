# KanaSwipe iOS 日语五十音滑动记忆 App PDM 文档（Markdown 扩展版）

> 文档版本：v1.2  
> 适用平台：iOS  
> 产品形态：移动端轻量记忆训练工具  
> 核心玩法：看假名，通过上下左右滑动选择正确读音  
> 重要补充：本版特别加入“可扩展架构设计”，方便后续接入词汇、听力、书写、JLPT、语法等新模块。  
> v1.2 更新：根据首个 SwiftUI 实现的代码评审，补充了实现状态、关键设计决议与已修复缺陷，详见 **§26 实现现状与评审修订记录**。文中带有“实现约定（v1.2）”标注的段落为本次新增的强约束。

---

## 1. 产品概述

### 1.1 产品名称

暂定名：**KanaSwipe**

中文定位：**日语五十音滑动记忆 App**

### 1.2 一句话介绍

KanaSwipe 是一款面向日语初学者的 iOS 记忆训练 App，用户通过上下左右滑动，把屏幕中央出现的平假名或片假名匹配到正确读音，从而用高频、轻量、快速反馈的方式记住五十音。

### 1.3 产品核心价值

传统五十音学习通常依赖表格背诵，用户容易感觉枯燥，且难以判断自己到底记住了哪些、哪些还混淆。KanaSwipe 的价值在于：

1. **降低学习门槛**：打开即可练，不需要复杂配置。
2. **提升练习速度**：滑动选择比点选更轻、更快，更适合碎片时间。
3. **强化即时反馈**：正确绿色闪烁，错误红色闪烁，让记忆反馈足够明确。
4. **自动记录错题**：每一次错误都沉淀到后台，用于后续复习调度。
5. **根据错误频率提高复习频率**：用户越容易错的假名，系统越频繁安排出现。
6. **为后续模块扩展预留结构**：未来可加入词汇、听力、书写、语法、JLPT 等模块，而不需要推倒重做。

---

## 2. 产品目标与非目标

### 2.1 产品目标

#### MVP 阶段目标

MVP 阶段重点只解决一个问题：

> 让用户快速记住平假名和片假名的字符与读音对应关系。

具体目标：

| 目标 | 说明 |
|---|---|
| 快速开始 | 用户进入 App 后，3 秒内能开始第一题 |
| 交互简单 | 用户只需要看假名，然后向正确读音方向滑动 |
| 反馈明确 | 正确绿色反馈，错误红色反馈，并显示正确答案 |
| 错题沉淀 | 后台记录错误假名、错误读音、错误次数、反应时间 |
| 智能复习 | 错得越多、越不熟的假名越容易再次出现 |
| 自定义练习 | 用户可设置平假名、片假名、混合练习、每日题量、每日新学数量 |

### 2.2 长期目标

长期可以发展成一款轻量但可持续扩展的日语基础训练 App：

| 阶段 | 方向 |
|---|---|
| v1.x | 五十音识别、错题本、学习统计、每日目标 |
| v2.x | 加入听音辨假名、假名转读音、读音转假名、平假名片假名转换 |
| v3.x | 加入 N5/N4 词汇、例词、音频、记忆卡片 |
| v4.x | 加入书写练习、笔顺、语法小练习、句子训练 |
| v5.x | 加入账号同步、多设备进度、内容包商城或自定义卡组 |

### 2.3 非目标

MVP 阶段不建议做得过重。

| 暂不作为 MVP 目标 | 原因 |
|---|---|
| 完整日语课程 | 五十音阶段产品要足够聚焦 |
| 复杂社交系统 | 早期价值不明确，开发成本高 |
| AI 口语评分 | 与五十音识别核心目标偏离较大 |
| 大量付费内容 | 早期应先验证核心练习体验 |
| 复杂游戏化系统 | 可能干扰学习主流程，后续再加 |

---

## 3. 用户画像与核心场景

### 3.1 目标用户

| 用户类型 | 特征 | 主要需求 |
|---|---|---|
| 日语零基础用户 | 刚开始学习日语，不熟悉五十音 | 记住假名和读音 |
| 自学用户 | 使用教材、网课或 App 自学 | 需要每日快速练习 |
| 备考用户 | 准备 JLPT N5/N4 | 需要打牢假名基础 |
| 动漫/游戏兴趣用户 | 因兴趣学习日语 | 希望学习过程更轻松 |
| 碎片化学习用户 | 通勤、排队、睡前学习 | 需要短时间高频练习 |

### 3.2 核心使用场景

#### 场景 A：第一次打开 App

用户不知道从哪里开始，App 应提供默认配置：

- 练习范围：平假名清音
- 每日新学：5 个
- 每日练习题量：60 题
- 每轮题数：20 题
- 练习模式：看假名选读音

用户只需点击“开始练习”。

#### 场景 B：每日复习

用户已经学过一部分五十音。打开 App 后首页显示：

- 今日待复习数量
- 今日新学数量
- 昨日正确率
- 连续学习天数
- 一个醒目的“开始今日练习”按钮

系统优先安排到期复习和高频错题。

#### 场景 C：错题强化

用户总是把某些假名读音混淆，例如：

- し / ち / つ
- そ / さ
- ぬ / め
- ン / ソ
- シ / ツ

App 自动把这些内容放入“错题本”和“混淆专项”，让用户集中练。

#### 场景 D：后续扩展学习

用户已经掌握五十音，希望继续学习：

- N5 词汇
- 听音辨假名
- 平片假名互转
- 常用例词
- 简单句子

产品架构需要支持这些模块作为独立学习模块接入。

---

## 4. 核心玩法设计

### 4.1 基础题型

题型名称：**看假名，滑动选择读音**

题目结构：

- 屏幕中央显示一个平假名或片假名。
- 屏幕上下左右四个方向各显示一个读音选项。
- 四个选项中包含：
  - 1 个正确读音
  - 3 个干扰读音
- 用户向某个方向滑动中央假名卡片。
- 系统判断用户选择的方向是否对应正确读音。

### 4.2 示例

题目：`あ`

| 方向 | 读音 |
|---|---|
| 上 | ka |
| 下 | a |
| 左 | so |
| 右 | mi |

用户向下滑动，系统判断为正确。

### 4.3 正确反馈

当用户滑向正确方向：

- 屏幕短暂绿色闪烁。
- 卡片向该方向飞出或轻微弹出。
- 可选轻触感反馈。
- 正确计数 +1。
- 进入下一题。

推荐反馈时长：**200ms - 350ms**。

### 4.4 错误反馈

当用户滑向错误方向：

- 屏幕短暂红色闪烁。
- 被选择的错误读音高亮红色。
- 正确读音高亮绿色。
- 可选较重触感反馈。
- 记录错误数据。
- 1 秒左右后进入下一题，或用户点击继续。

MVP 建议错误后自动进入下一题，但在设置中允许用户开启“错误后暂停查看”。

### 4.5 滑动方向映射原则

非常重要：**读音选项不能固定在某个方向**。

例如不能长期让 `a` 总在上方，`ka` 总在左方。否则用户可能记住方向，而不是记住假名读音。

正确做法：

- 每一题重新随机分配四个读音的位置。
- 正确答案随机出现在上下左右任意方向。
- 避免连续多题正确答案都在同一方向。
- 可以加入方向均衡策略，让一轮练习中四个方向的正确答案分布接近均匀。

### 4.6 题目切换节奏

推荐默认节奏：

| 用户行为 | 系统响应 |
|---|---|
| 正确 | 绿色反馈 250ms 后进入下一题 |
| 错误 | 红色反馈，显示正确答案 800ms 后进入下一题 |
| 连续错误 | 可以放慢节奏，提示“这个假名稍后还会再出现” |
| 连续正确 | 保持快节奏，不打断用户 |

---

## 5. 练习模式设计

### 5.1 今日练习模式

这是首页主入口，也是 MVP 最重要的模式。

系统根据用户学习状态自动生成今日题目。

推荐默认配置：

| 配置项 | 默认值 | 说明 |
|---|---:|---|
| 每日新学假名 | 5 个 | 新用户负担较低 |
| 每日总题量 | 60 题 | 约 5-10 分钟完成 |
| 每轮题数 | 20 题 | 一轮较短，适合碎片时间 |
| 复习优先级 | 高 | 先复习到期内容，再加入新内容 |
| 错题回收 | 开启 | 本轮答错内容会在稍后再次出现 |

今日题目构成建议：

| 类型 | 占比 | 说明 |
|---|---:|---|
| 到期复习 | 50% | 根据间隔重复算法安排 |
| 近期错题 | 30% | 最近答错或低准确率内容 |
| 今日新学 | 20% | 新增 3-8 个假名 |

当用户刚开始学习时，新学占比可以更高；当用户学完全部五十音后，复习和错题占比更高。

> 实现约定（v1.2）：上述 50/30/20 为**目标占比**，非硬约束。当前 MVP 按 §7.5 允许的“简单排序”实现——用相对权重（到期×3、薄弱×2、新学×2）拼装题池后洗牌抽取，实际占比随各桶可用数量浮动。其中“薄弱项”当前定义为 `wrongCount > 0 || masteryLevel <= 2`（较 §5.1 的“近期错题”更宽）。若后续要严格命中 50/30/20，应改为按 target 显式分配名额并定义“近期错题”的时间窗/准确率阈值（已在 §26 列为后续项）。

### 5.2 自由练习模式

用户自行选择练习范围。

可选范围：

- 平假名
- 片假名
- 平假名 + 片假名混合
- 清音
- 浊音
- 半浊音
- 拗音
- 易混淆假名
- 只练错题
- 自定义假名列表

### 5.3 错题复习模式

只出现用户曾经答错、近期正确率低、反应时间过长的假名。

错题复习排序规则：

1. 错误次数多的优先。
2. 最近刚错的优先。
3. 连续错的优先。
4. 与其他假名混淆严重的优先。
5. 很久没复习的错题优先。

### 5.4 极速模式

用于已经学过五十音的用户进行快速巩固。

特点：

- 每题限时，例如 2 秒或 3 秒。
- 答对立即下一题。
- 答错不暂停，只在结束总结中展示错题。
- 更强调反应速度。

MVP 可以暂不开发，但架构要预留。

### 5.5 学习模式

在正式练习之前，用户可以查看假名卡片。

每张卡片包含：

- 平假名
- 片假名
- 罗马音
- 行列信息
- 示例词，后续可加
- 音频，后续可加
- 笔顺，后续可加

---

## 6. 每日练习数量与用户设置

### 6.1 推荐设置方案

为了避免用户一开始就被配置项吓到，建议提供三档预设。

| 模式 | 每日题量 | 每日新学 | 适合用户 |
|---|---:|---:|---|
| 轻量 | 30 题 | 3 个 | 每天只有 3-5 分钟 |
| 标准 | 60 题 | 5 个 | 默认推荐 |
| 强化 | 100 题 | 8 个 | 想快速掌握五十音 |

用户也可以自定义：

- 每日总题量：20 - 200 题
- 每轮题数：10 / 20 / 30 / 50
- 每日新学假名：0 - 15 个
- 是否启用错题回收
- 是否练习片假名
- 是否混合平假名与片假名
- 是否开启声音
- 是否开启触感反馈
- 是否朗读读音（默认开启，划动后日语语音朗读当前假名）
- 朗读语速（0.5–1.25 倍，默认 0.75 倍）

### 6.2 新用户默认流程

第一次打开 App 时不建议让用户填写很多设置。

推荐流程：

1. 欢迎页：一句话说明玩法。
2. 选择目标：轻量 / 标准 / 强化。
3. 选择开始内容：平假名 / 片假名 / 混合。
4. 进入第一轮练习。

默认推荐：**标准模式 + 平假名清音 + 每日新学 5 个 + 每日 60 题**。

### 6.3 自动调整机制

系统可以根据用户表现动态建议调整。

| 用户表现 | 系统建议 |
|---|---|
| 连续 3 天完成率低于 50% | 建议降低每日题量 |
| 连续 3 天正确率高于 90% | 建议增加每日新学数量 |
| 错题堆积过多 | 暂停新学，优先复习错题 |
| 单次练习错误率高于 40% | 下一轮降低新题比例 |
| 反应时间明显变长 | 减少题量或提醒休息 |

---

## 7. 错题与间隔重复算法

### 7.1 记录维度

每次答题都应该记录，而不仅仅是记录“对/错”。

每条答题记录建议包含：

| 字段 | 说明 |
|---|---|
| attempt_id | 答题记录 ID |
| user_id | 用户 ID，本地用户也需要匿名 ID |
| session_id | 本次练习 ID |
| module_id | 所属学习模块，五十音模块为 kana_basic |
| item_id | 当前假名 ID，例如 hiragana_a |
| item_type | 内容类型，例如 kana / vocab / grammar |
| prompt | 展示给用户的题目，例如 あ |
| correct_answer | 正确读音，例如 a |
| selected_answer | 用户选择的读音，例如 ka |
| selected_direction | 用户滑动方向，例如 up |
| correct_direction | 正确答案所在方向 |
| is_correct | 是否正确 |
| response_time_ms | 反应时间 |
| created_at | 答题时间 |
| app_version | App 版本 |
| content_version | 内容包版本 |

### 7.2 每个假名的学习状态

每个假名对应一条用户学习进度记录。

| 字段 | 说明 |
|---|---|
| item_id | 假名 ID |
| module_id | 所属模块 |
| seen_count | 出现次数 |
| correct_count | 答对次数 |
| wrong_count | 答错次数 |
| current_streak | 当前连续答对次数 |
| wrong_streak | 当前连续答错次数 |
| mastery_level | 掌握等级，0-5 |
| mastery_score | 掌握分，0-100 |
| last_seen_at | 最近出现时间 |
| last_wrong_at | 最近错误时间 |
| next_review_at | 下次复习时间 |
| interval_minutes | 当前复习间隔 |
| ease_factor | 记忆容易度 |
| average_response_time_ms | 平均反应时间 |
| confusion_map | 常混淆读音统计 |

### 7.3 MVP 简化版复习算法

MVP 不需要一开始就做复杂算法。可以采用简单、可解释、可调试的等级制。

#### 掌握等级

| 等级 | 状态 | 下次复习间隔 |
|---:|---|---:|
| 0 | 未学习 / 完全不熟 | 当前练习内再次出现 |
| 1 | 刚认识 | 10 分钟 |
| 2 | 初步记住 | 1 天 |
| 3 | 基本掌握 | 3 天 |
| 4 | 比较熟练 | 7 天 |
| 5 | 已掌握 | 14 - 30 天 |

> 实现约定（v1.2）：全局以 `masteryLevel >= 5` 作为“已掌握”的唯一判定（见 `UserItemProgress.isMastered`）。首页“已掌握”计数、假名表绿色状态、错题统计的“非已掌握”过滤都复用同一判定，避免同一假名在不同页面同时被算作“已掌握”和“错题”。“易错”（近期正确率 < 0.75）与“已掌握”互斥；等级达到 5 时优先显示为已掌握，即使历史上曾答错。本约定同时统一了 §14.1“已掌握假名数”与 §14.2 假名表状态色的口径。

#### 答对时

根据反应速度调整升级幅度。

| 情况 | 处理 |
|---|---|
| 快速答对，例如小于 1.5 秒 | mastery_level +1，mastery_score 大幅增加 |
| 正常答对，例如 1.5-3 秒 | mastery_level +1，mastery_score 正常增加 |
| 慢速答对，例如大于 3 秒 | mastery_level 不一定升级，只小幅增加分数 |

#### 答错时

| 情况 | 处理 |
|---|---|
| 第一次答错 | mastery_level -1，加入本轮回收队列 |
| 连续答错 | mastery_level 降到 0 或 1，提高复习权重 |
| 选错同一个读音多次 | 写入 confusion_map，生成混淆专项 |
| 已掌握后又答错 | 下调到 2 或 3，缩短复习间隔 |

### 7.4 本轮错题回收

为了让用户马上巩固错误内容，一轮练习内应做错题回收。

建议规则：

- 答错的假名不立即下一题重复，避免用户凭短时记忆机械答对。
- 插入 3-5 道其他题后再出现。
- 如果再次答错，则继续回收。
- 如果连续两次答对，则从本轮回收队列移除。

### 7.5 复习优先级评分

题目抽取时，可以为每个假名计算一个优先级分数。

示例：

```text
priority_score =
  due_score * 0.35 +
  wrong_rate_score * 0.25 +
  recent_wrong_score * 0.20 +
  low_mastery_score * 0.15 +
  slow_response_score * 0.05
```

解释：

| 因子 | 说明 |
|---|---|
| due_score | 是否已经到复习时间 |
| wrong_rate_score | 错误率越高分越高 |
| recent_wrong_score | 最近答错分越高 |
| low_mastery_score | 掌握度越低分越高 |
| slow_response_score | 反应越慢分越高 |

MVP 可以先使用简单排序；后续再逐步调整权重。

---

## 8. 干扰选项生成策略

### 8.1 基础规则

每一题有四个读音选项：1 个正确，3 个干扰。

生成要求：

1. 不能出现重复选项。
2. 正确答案必须存在。
3. 干扰项不能与正确答案完全相同。
4. 选项方向随机分配。
5. 如果用户常混淆某些读音，优先把这些读音作为干扰项。

### 8.2 难度分层

| 难度 | 干扰项策略 | 示例 |
|---|---|---|
| 简单 | 随机不同读音 | あ 的干扰可以是 ka、so、mi |
| 中等 | 同一行或同一段附近 | か 的干扰可以是 ki、ku、ko |
| 困难 | 用户历史混淆读音 | し 的干扰可以是 chi、tsu、su |
| 专项 | 只出易混淆组 | シ / ツ / ソ / ン |

### 8.3 易混淆组建议

| 类型 | 易混淆内容 |
|---|---|
| 读音相近 | し / ち / つ |
| 形状相近平假名 | さ / き，ぬ / め，ね / れ / わ |
| 形状相近片假名 | シ / ツ，ソ / ン，ク / ケ |
| 罗马音特殊 | ふ = fu，ち = chi，つ = tsu，し = shi |
| 重复读音问题 | じ / ぢ，ず / づ |

### 8.4 特殊读音处理

有些假名在罗马音中可能存在歧义或多个写法。

| 假名 | 推荐主显示 | 备注 |
|---|---|---|
| し | shi | 不建议显示 si，除非用户选择训令式罗马音 |
| ち | chi | 不建议显示 ti |
| つ | tsu | 不建议显示 tu |
| ふ | fu | 不建议显示 hu |
| じ | ji | 与 ぢ 都可能显示 ji，选项中避免同时出现相同标签 |
| ぢ | ji / di | 默认可显示 ji，详情页说明特殊性 |
| ず | zu | 与 づ 都可能显示 zu，选项中避免同时出现相同标签 |
| づ | zu / du | 默认可显示 zu，详情页说明特殊性 |
| を | wo | 五十音学习阶段建议显示 wo，后续说明助词中常读 o |
| ん | n | 独立鼻音 |

---

## 9. 页面与信息架构

### 9.1 MVP 页面结构

```text
App
├── 首页 Home
│   ├── 今日目标卡片
│   ├── 开始今日练习按钮
│   ├── 今日进度
│   └── 最近错题入口
├── 练习页 Practice
│   ├── 假名卡片
│   ├── 上下左右读音选项
│   ├── 进度条
│   ├── 正误反馈
│   └── 暂停按钮
├── 结果页 Session Summary
│   ├── 本轮正确率
│   ├── 用时
│   ├── 错题列表
│   ├── 继续练习
│   └── 复习错题
├── 错题本 Mistake Book
│   ├── 高频错误
│   ├── 最近错误
│   ├── 混淆读音
│   └── 单个假名详情
├── 假名表 Kana Chart
│   ├── 平假名表
│   ├── 片假名表
│   └── 掌握状态
└── 设置 Settings
    ├── 练习范围
    ├── 每日题量
    ├── 每日新学数量
    ├── 音效与触感
    └── 数据重置
```

### 9.2 后续扩展后的页面结构

```text
App
├── 首页 Home
├── 练习 Practice
├── 模块 Module Center
│   ├── 五十音基础
│   ├── 听音辨假名
│   ├── 片假名专项
│   ├── N5 词汇
│   ├── 书写练习
│   └── 自定义卡组
├── 统计 Stats
├── 错题 Mistakes
├── 内容库 Library
└── 设置 Settings
```

### 9.3 首页设计

首页需要让用户知道“今天该做什么”。

建议模块：

| 区域 | 内容 |
|---|---|
| 顶部 | 问候语、连续学习天数 |
| 今日目标 | 今日待完成题数、完成进度 |
| 主按钮 | 开始今日练习 |
| 快捷入口 | 错题复习、自由练习、假名表 |
| 数据反馈 | 昨日正确率、最容易错的 3 个假名 |

### 9.4 练习页设计

练习页应尽量简洁，避免干扰。

核心元素：

- 中央假名卡片，大字号显示。
- 四个方向读音选项。
- 顶部进度条，例如 7 / 20。
- 右上角暂停按钮。
- 底部可选显示当前模式，例如“平假名清音”。

> 实现约定（v1.2）：进度条与题号的**分母固定为本轮宣告的题量**；§7.4 错题回收插入的题目视为“附加题”，只会延后本轮结束，不改变分母，进度条永不回退。（修复了回收插入导致 “7/20 → 7/21” 进度回退的缺陷。）
>
> 修订（R19/R20 用户反馈，R20 取代 R19 的“达标截断”方案）：
> - **回收附加题一道不删**：本轮总量 = 宣告题量 + 回收插入的错题附加题，全部答完才结算（每日练习即“每日剩余题量 + 今日错题”）。
> - **剩余题数如实显示**：进度文案改为“剩余 N 题”，答错插入回收题时剩余数即时 +1，用户始终能看到还要练多少（取代原先固定分母的 “7 / 20”——固定分母会让附加题不可见，造成“练不完”的困惑）。
> - **单退出按钮 + 退出先总结**：练习页只保留左上角一个退出按钮（移除右上 ✕ 与系统返回并存的冗余）；已作答时退出先显示本次总结，学习记录不会静默丢弃。

推荐视觉层级：

1. 假名最大。
2. 四个读音选项清晰但不抢焦点。
3. 进度信息弱化。
4. 设置入口隐藏到暂停菜单。

> 实现约定（v1.2）：中央假名卡片为**自适应正方形**，按可用宽度计算边长（`width - 2×侧选项宽 - 2×间距`，约束在 120–250pt），字号取卡片边长 ×0.52，因此在各尺寸 iPhone 上都尽量大且不溢出。上/下选项为与卡片**等宽**的横向胶囊，左/右选项为与卡片**等高**的纵向长条，四向选项与卡片构成协调的方向盘式整体（取代了早期固定 154pt、在小屏会超宽的布局）。

### 9.5 结果页设计

每轮结束后展示：

| 指标 | 说明 |
|---|---|
| 正确率 | 本轮答对比例 |
| 用时 | 本轮总用时 |
| 平均反应时间 | 判断熟练度 |
| 错题数量 | 引导进入错题复习 |
| 掌握提升 | 哪些假名升级了 |

结果页操作：

- 再来一轮
- 复习错题
- 回到首页
- 调整今日目标

> 实现约定（v1.2）：结果页已包含“掌握提升”板块（展示本轮 `masteryLevel` 上升的假名）与“调整今日目标”入口（以 sheet 形式打开设置页）。掌握提升数据来自答题时记录的等级变化，参见 `SessionSummary.leveledUp`。

---

## 10. 可扩展性设计重点

本章节是本版文档的重要补充。为了让 App 后续可以加入其他学习模块，MVP 阶段就不能把“五十音题目逻辑”写死在页面里。需要从一开始把内容、题型、调度、统计、UI 组件做适度解耦。

### 10.1 扩展性原则

| 原则 | 说明 |
|---|---|
| 内容与 UI 分离 | 页面只负责展示题目，不直接硬编码假名数组 |
| 题型与模块分离 | 五十音、词汇、听力、语法都可以实现统一题型接口 |
| 复习算法通用 | 错题、掌握度、下次复习时间应适用于所有模块 |
| 数据表预留 module_id | 所有学习记录都标记来自哪个模块 |
| 内容包版本化 | 后续更新内容时不破坏旧学习记录 |
| 统计事件通用 | 答题事件字段应适配不同题型 |
| 功能开关预留 | 新模块可以灰度开放或隐藏 |
| 本地优先 | MVP 离线可用，后续再接云同步 |

### 10.2 推荐的模块化产品架构

```mermaid
graph TD
    A[App Shell] --> B[Home]
    A --> C[Practice Engine]
    A --> D[Module Center]
    A --> E[Stats]
    A --> F[Settings]

    C --> G[Question Renderer]
    C --> H[Answer Evaluator]
    C --> I[Review Scheduler]
    C --> J[Attempt Logger]

    D --> K[Kana Module]
    D --> L[Vocabulary Module]
    D --> M[Listening Module]
    D --> N[Writing Module]
    D --> O[Grammar Module]

    K --> P[Content Provider]
    L --> P
    M --> P
    N --> P
    O --> P

    J --> Q[Local Database]
    I --> Q
    E --> Q
```

### 10.3 模块定义

未来每个学习模块都应符合统一结构。

```text
LearningModule
├── module_id
├── module_name
├── module_version
├── supported_question_types
├── content_provider
├── question_generator
├── answer_evaluator
├── review_policy
├── stats_provider
└── settings_schema
```

示例模块：

| module_id | 模块名称 | 内容类型 | 可用题型 |
|---|---|---|---|
| kana_basic | 五十音基础 | kana | 看假名选读音、看读音选假名 |
| kana_listening | 听音辨假名 | kana_audio | 听音选假名 |
| kana_writing | 假名书写 | stroke | 看读音写假名、描红 |
| vocab_n5 | N5 词汇 | vocabulary | 看日文选中文、看中文选日文 |
| phrase_basic | 基础短句 | sentence | 句子理解、听句选择 |
| grammar_n5 | N5 语法 | grammar | 选择填空、判断正误 |
| custom_deck | 自定义卡组 | mixed | 卡片记忆、选择题 |

### 10.4 通用练习引擎

不要为每个模块都写一套练习页。应设计一个通用 Practice Engine。

Practice Engine 负责：

1. 根据模块和用户状态生成题目。
2. 渲染对应题型 UI。
3. 接收用户答案。
4. 判断正误。
5. 触发动画和反馈。
6. 记录答题事件。
7. 更新复习计划。
8. 在一轮结束后生成结果。

五十音滑动题只是其中一种题型。

### 10.5 题型协议设计

建议抽象出题型协议。

Swift 示例：

```swift
protocol PracticeQuestion {
    var questionId: String { get }
    var moduleId: String { get }
    var itemId: String { get }
    var questionType: QuestionType { get }
    var prompt: QuestionPrompt { get }
    var options: [AnswerOption] { get }
    var correctAnswerId: String { get }
    var metadata: [String: String] { get }
}

enum QuestionType: String, Codable {
    case swipeKanaToReading
    case multipleChoice
    case listeningChoice
    case typing
    case handwriting
    case trueFalse
}

struct AnswerOption: Identifiable, Codable {
    let id: String
    let label: String
    let value: String
    let direction: SwipeDirection?
}

enum SwipeDirection: String, Codable {
    case up
    case down
    case left
    case right
}
```

这样未来加入“听音辨假名”时，只需要新增 `listeningChoice` 渲染器，而不需要改动五十音数据结构。

### 10.6 模块协议设计

```swift
protocol LearningModule {
    var id: String { get }
    var name: String { get }
    var version: String { get }
    var supportedQuestionTypes: [QuestionType] { get }

    func loadContent() async throws -> [LearningItem]
    func generateQuestions(context: PracticeContext) async throws -> [PracticeQuestion]
    func evaluate(question: PracticeQuestion, answer: UserAnswer) -> EvaluationResult
    func makeReviewPlan(context: ReviewContext) async throws -> [ReviewItem]
}
```

> 实现约定（v1.2）：当前 MVP 落地的 `LearningModule` 协议是**同步、非 throwing** 的，且暂未包含 `makeReviewPlan`（批量复习计划由 `selectItems` + 逐题 `ReviewScheduler` 覆盖），同时新增了两个供练习层复用的方法：`item(withId:)` 与 `makeRecycleQuestion(...)`，以便练习页完全依赖 `any LearningModule` 而不触碰 kana 细节。`loadContent/generateQuestions` 改为 `async throws` 以及补充 `makeReviewPlan/ReviewItem`，列为**接入内容包（§10.9）前的技术债**——届时从本地内置 JSON 转为可远程加载内容时一并迁移。

### 10.7 通用内容模型

内容不要只为五十音设计，应抽象为 LearningItem。

```swift
struct LearningItem: Identifiable, Codable {
    let id: String
    let moduleId: String
    let itemType: LearningItemType
    let displayText: String
    let primaryAnswer: String
    let alternativeAnswers: [String]
    let tags: [String]
    let metadata: [String: String]
    let contentVersion: String
}

enum LearningItemType: String, Codable {
    case kana
    case vocabulary
    case sentence
    case grammar
    case audio
    case writing
}
```

五十音中的 `あ` 可以被表示为：

```json
{
  "id": "hiragana_a",
  "moduleId": "kana_basic",
  "itemType": "kana",
  "displayText": "あ",
  "primaryAnswer": "a",
  "alternativeAnswers": [],
  "tags": ["hiragana", "gojuon", "a_row", "a_column"],
  "metadata": {
    "kanaType": "hiragana",
    "row": "a",
    "column": "a",
    "katakana": "ア"
  },
  "contentVersion": "kana_basic_1.0.0"
}
```

N5 词汇中的 `猫` 未来也可以表示为：

```json
{
  "id": "vocab_n5_neko",
  "moduleId": "vocab_n5",
  "itemType": "vocabulary",
  "displayText": "猫",
  "primaryAnswer": "猫；ねこ；cat",
  "alternativeAnswers": ["ねこ"],
  "tags": ["n5", "noun", "animal"],
  "metadata": {
    "reading": "ねこ",
    "meaning_zh": "猫",
    "meaning_en": "cat"
  },
  "contentVersion": "vocab_n5_1.0.0"
}
```

### 10.8 数据库扩展设计

所有核心表都应包含 `module_id`，避免未来只支持五十音。

#### 表：learning_items

| 字段 | 类型 | 说明 |
|---|---|---|
| id | String | 内容 ID |
| module_id | String | 模块 ID |
| item_type | String | kana / vocabulary / grammar 等 |
| display_text | String | 展示内容 |
| primary_answer | String | 主答案 |
| alternative_answers_json | String | 其他可接受答案 |
| tags_json | String | 标签 |
| metadata_json | String | 扩展字段 |
| content_version | String | 内容版本 |
| is_active | Bool | 是否启用 |

#### 表：user_item_progress

| 字段 | 类型 | 说明 |
|---|---|---|
| id | String | 进度记录 ID |
| user_id | String | 用户 ID |
| module_id | String | 模块 ID |
| item_id | String | 内容 ID |
| item_type | String | 内容类型 |
| seen_count | Int | 出现次数 |
| correct_count | Int | 正确次数 |
| wrong_count | Int | 错误次数 |
| mastery_level | Int | 掌握等级 |
| mastery_score | Double | 掌握分 |
| ease_factor | Double | 容易度 |
| interval_minutes | Int | 间隔时间 |
| next_review_at | Date | 下次复习时间 |
| last_seen_at | Date | 最近出现 |
| last_wrong_at | Date | 最近错误 |
| metadata_json | String | 模块自定义进度 |

#### 表：practice_sessions

| 字段 | 类型 | 说明 |
|---|---|---|
| id | String | 练习 ID |
| user_id | String | 用户 ID |
| module_id | String | 模块 ID |
| session_type | String | daily / free / mistake / speed |
| started_at | Date | 开始时间 |
| ended_at | Date | 结束时间 |
| total_questions | Int | 总题数 |
| correct_count | Int | 正确数 |
| wrong_count | Int | 错误数 |
| average_response_time_ms | Int | 平均反应时间 |
| settings_snapshot_json | String | 当时设置快照 |

#### 表：practice_attempts

| 字段 | 类型 | 说明 |
|---|---|---|
| id | String | 答题记录 ID |
| session_id | String | 练习 ID |
| user_id | String | 用户 ID |
| module_id | String | 模块 ID |
| item_id | String | 内容 ID |
| question_type | String | 题型 |
| prompt_json | String | 题目内容 |
| options_json | String | 选项 |
| correct_answer | String | 正确答案 |
| selected_answer | String | 用户答案 |
| is_correct | Bool | 是否正确 |
| response_time_ms | Int | 反应时间 |
| extra_json | String | 额外数据，例如滑动方向、音频播放次数 |
| created_at | Date | 创建时间 |

### 10.9 内容包机制

为了方便后续添加新模块，建议把学习内容做成内容包。

内容包结构：

```text
content-pack-kana-basic/
├── manifest.json
├── items.json
├── distractor_rules.json
├── confusion_groups.json
├── audio/
└── images/
```

manifest 示例：

```json
{
  "moduleId": "kana_basic",
  "moduleName": "五十音基础",
  "version": "1.0.0",
  "locale": "zh-Hans",
  "supportedQuestionTypes": [
    "swipeKanaToReading",
    "multipleChoice"
  ],
  "contentFiles": [
    "items.json",
    "distractor_rules.json",
    "confusion_groups.json"
  ]
}
```

好处：

- 后续新增 N5 词汇时，只需要增加一个新内容包。
- 内容可远程更新，也可本地内置。
- 内容版本可追踪，避免更新后学习记录错乱。
- 可以支持多语言解释，例如中文、英文。

### 10.10 功能开关与灰度发布

未来添加新模块时，建议不要直接写死显示在首页，而是通过 Feature Flag 控制。

示例：

```json
{
  "features": {
    "kana_basic": true,
    "kana_listening": false,
    "vocab_n5": false,
    "writing_practice": false,
    "cloud_sync": false
  }
}
```

用途：

- MVP 隐藏未完成模块。
- TestFlight 用户可提前体验新模块。
- 避免半成品功能影响正式用户。
- 方便做 A/B 测试。

> 实现现状（v1.2）：目前仅有 `kana_basic` 一个模块，尚未引入 Feature Flag 机制（可接受）。**在加入第二个模块之前**，应先落地此开关机制并将其作为 Module Center 显隐的前置条件（已在 §26 列为前置项）。

### 10.11 路由与导航预留

MVP 可以只有首页、练习、错题、设置。但底层路由应支持模块化。

推荐路由模型：

```swift
enum AppRoute: Hashable {
    case home
    case moduleCenter
    case moduleDetail(moduleId: String)
    case practice(moduleId: String, sessionType: SessionType)
    case sessionSummary(sessionId: String)
    case mistakeBook(moduleId: String?)
    case stats(moduleId: String?)
    case settings
}
```

这样后续新增模块时，不需要重写导航逻辑。

### 10.12 UI 组件扩展

练习页中的 UI 应拆成可复用组件。

| 组件 | 用途 | 后续复用 |
|---|---|---|
| PracticeContainerView | 练习页容器 | 所有题型复用 |
| SwipeAnswerView | 滑动题 | 五十音、词汇快速选择 |
| MultipleChoiceView | 点选题 | 词汇、语法 |
| AudioQuestionView | 音频题 | 听力模块 |
| ResultFeedbackView | 正误反馈 | 所有题型 |
| SessionProgressView | 进度条 | 所有练习 |
| MistakeListView | 错题列表 | 所有模块 |
| StatCardView | 统计卡片 | 首页和统计页 |

### 10.13 复习算法扩展

MVP 可以用简化等级制，但代码应抽象成 `ReviewScheduler`。

```swift
protocol ReviewScheduler {
    func nextReview(
        progress: UserItemProgress,
        result: EvaluationResult,
        context: ReviewContext
    ) -> ReviewUpdate
}
```

后续可以替换为：

- 简单等级制算法
- SM-2 类算法
- FSRS 类算法
- 自研基于错误率的算法
- 不同模块专用算法

重点是：**练习页不应该知道具体复习算法**。

### 10.14 统计系统扩展

统计系统不要只统计“五十音正确率”，而应支持模块维度。

通用统计指标：

| 指标 | 适用范围 |
|---|---|
| 今日完成题数 | 所有模块 |
| 正确率 | 所有题型 |
| 平均反应时间 | 选择题、滑动题 |
| 连续学习天数 | 全局 |
| 掌握项目数 | 所有学习内容 |
| 错题数量 | 所有模块 |
| 高频混淆项 | 五十音、词汇 |
| 到期复习数 | 所有间隔重复内容 |

统计查询应支持：

- 全局统计
- 按 module_id 统计
- 按 item_type 统计
- 按时间范围统计
- 按题型统计

---

## 11. 技术架构建议

### 11.1 技术栈建议

| 层级 | 推荐方案 | 说明 |
|---|---|---|
| UI | SwiftUI | 适合快速构建 iOS 交互界面 |
| 架构 | MVVM + Service Layer | 清晰、容易扩展 |
| 本地数据 | SwiftData / Core Data / SQLite | MVP 可用 SwiftData，重扩展可考虑 SQLite/GRDB |
| 动画 | SwiftUI Animation | 足够实现滑动和反馈 |
| 触感 | Core Haptics / UIImpactFeedbackGenerator | 正误反馈 |
| 音频 | AVFoundation | 后续发音、听力模块 |
| 同步 | CloudKit / 自建 API | 后续多设备同步 |
| 远程配置 | 本地 JSON 起步，后续 Remote Config | 控制模块开关 |

### 11.2 推荐项目目录

```text
KanaSwipe/
├── App/
│   ├── KanaSwipeApp.swift
│   ├── AppRouter.swift
│   └── AppEnvironment.swift
├── Core/
│   ├── Models/
│   │   ├── LearningItem.swift
│   │   ├── PracticeQuestion.swift
│   │   ├── UserItemProgress.swift
│   │   └── PracticeAttempt.swift
│   ├── Protocols/
│   │   ├── LearningModule.swift
│   │   ├── QuestionGenerator.swift
│   │   ├── AnswerEvaluator.swift
│   │   └── ReviewScheduler.swift
│   ├── Services/
│   │   ├── PracticeEngine.swift
│   │   ├── ProgressService.swift
│   │   ├── StatsService.swift
│   │   └── ContentService.swift
│   └── Utilities/
│       ├── DateProvider.swift
│       ├── Randomizer.swift
│       └── HapticsManager.swift
├── Modules/
│   ├── KanaBasic/
│   │   ├── KanaBasicModule.swift
│   │   ├── KanaQuestionGenerator.swift
│   │   ├── KanaAnswerEvaluator.swift
│   │   ├── KanaContent.json
│   │   └── KanaConfusionGroups.json
│   ├── KanaListening/
│   ├── VocabularyN5/
│   └── WritingPractice/
├── Features/
│   ├── Home/
│   ├── Practice/
│   ├── MistakeBook/
│   ├── KanaChart/
│   ├── Stats/
│   └── Settings/
├── SharedUI/
│   ├── Components/
│   ├── Theme/
│   └── Animations/
└── Resources/
    ├── ContentPacks/
    └── Assets.xcassets
```

### 11.3 分层职责

| 层 | 职责 | 不应做的事 |
|---|---|---|
| View | 展示 UI、接收用户操作 | 不直接生成题目、不直接写数据库 |
| ViewModel | 管理页面状态、调用服务 | 不硬编码内容数据 |
| PracticeEngine | 控制一轮练习流程 | 不关心具体 UI 样式 |
| Module | 提供内容、题目生成、答案判断 | 不直接操作页面导航 |
| ReviewScheduler | 计算复习时间和掌握度 | 不直接展示弹窗 |
| Repository | 数据读写 | 不包含业务判断 |

### 11.4 练习流程时序

```mermaid
sequenceDiagram
    participant User
    participant View
    participant ViewModel
    participant Engine as PracticeEngine
    participant Module as KanaModule
    participant Scheduler as ReviewScheduler
    participant DB as LocalDatabase

    User->>View: 点击开始练习
    View->>ViewModel: startSession()
    ViewModel->>Engine: createSession(moduleId, settings)
    Engine->>Module: generateQuestions(context)
    Module-->>Engine: questions
    Engine-->>ViewModel: firstQuestion
    ViewModel-->>View: render question

    User->>View: 向某方向滑动
    View->>ViewModel: submitAnswer(direction)
    ViewModel->>Engine: evaluateAnswer(question, answer)
    Engine->>Module: evaluate(question, answer)
    Module-->>Engine: result
    Engine->>DB: saveAttempt(result)
    Engine->>Scheduler: updateProgress(result)
    Scheduler->>DB: saveProgress(update)
    Engine-->>ViewModel: feedback + nextQuestion
    ViewModel-->>View: show feedback and next
```

---

## 12. 数据内容：五十音基础数据结构

### 12.1 清音基础表

| 行 | 平假名 | 片假名 | 罗马音 |
|---|---|---|---|
| あ行 | あ | ア | a |
| あ行 | い | イ | i |
| あ行 | う | ウ | u |
| あ行 | え | エ | e |
| あ行 | お | オ | o |
| か行 | か | カ | ka |
| か行 | き | キ | ki |
| か行 | く | ク | ku |
| か行 | け | ケ | ke |
| か行 | こ | コ | ko |
| さ行 | さ | サ | sa |
| さ行 | し | シ | shi |
| さ行 | す | ス | su |
| さ行 | せ | セ | se |
| さ行 | そ | ソ | so |
| た行 | た | タ | ta |
| た行 | ち | チ | chi |
| た行 | つ | ツ | tsu |
| た行 | て | テ | te |
| た行 | と | ト | to |
| な行 | な | ナ | na |
| な行 | に | ニ | ni |
| な行 | ぬ | ヌ | nu |
| な行 | ね | ネ | ne |
| な行 | の | ノ | no |
| は行 | は | ハ | ha |
| は行 | ひ | ヒ | hi |
| は行 | ふ | フ | fu |
| は行 | へ | ヘ | he |
| は行 | ほ | ホ | ho |
| ま行 | ま | マ | ma |
| ま行 | み | ミ | mi |
| ま行 | む | ム | mu |
| ま行 | め | メ | me |
| ま行 | も | モ | mo |
| や行 | や | ヤ | ya |
| や行 | ゆ | ユ | yu |
| や行 | よ | ヨ | yo |
| ら行 | ら | ラ | ra |
| ら行 | り | リ | ri |
| ら行 | る | ル | ru |
| ら行 | れ | レ | re |
| ら行 | ろ | ロ | ro |
| わ行 | わ | ワ | wa |
| わ行 | を | ヲ | wo |
| ん | ん | ン | n |

### 12.2 后续内容范围

| 内容 | MVP 是否包含 | 后续建议 |
|---|---|---|
| 清音 | 包含 | 核心内容 |
| 浊音 | 可包含 | 建议 v1.0 或 v1.1 |
| 半浊音 | 可包含 | 与浊音一起 |
| 拗音 | 后续 | 用户掌握清音后再解锁 |
| 长音 | 后续 | 词汇模块中引入 |
| 促音 | 后续 | 词汇模块中引入 |
| 音频 | 后续 | 可作为听力模块基础 |
| 笔顺 | 后续 | 可作为书写模块基础 |

---

## 13. 关键交互细节

### 13.1 手势识别

滑动判断建议：

| 参数 | 建议值 |
|---|---:|
| 最小滑动距离 | 40 - 60 pt |
| 最小速度 | 可选，不强制 |
| 方向判定 | 根据水平/垂直位移绝对值较大的一方 |
| 取消区域 | 滑动距离不足则回弹 |
| 防误触 | 一题提交后锁定输入直到进入下一题 |

### 13.2 动画细节

| 状态 | 动画 |
|---|---|
| 等待答题 | 卡片轻微浮动或静止 |
| 拖动中 | 卡片跟随手指移动，轻微旋转 |
| 答对 | 卡片飞向正确方向，背景绿色闪烁 |
| 答错 | 卡片轻微抖动，背景红色闪烁，正确答案亮起 |
| 下一题 | 新卡片淡入或从下方进入 |

### 13.3 反馈设计

| 反馈类型 | 正确 | 错误 |
|---|---|---|
| 颜色 | 绿色 | 红色 |
| 触感 | 轻触 | 稍重触感 |
| 音效 | 清脆提示音 | 低沉提示音 |
| 朗读 | 朗读该假名读音 | 朗读该假名读音 |
| 文案 | 正确 | 正确答案：a |

> 实现约定（v1.2）：划动/点选提交后，**无论对错都用日语语音（`AVSpeechSynthesizer`，`ja-JP`）朗读当前假名**——朗读假名本身（如 あ / カ）即为其正确读音，比朗读罗马音更自然准确。由设置项“朗读读音”控制，默认开启；并提供**朗读语速**调节：以相对系统默认语速的倍率表示，范围 0.5–1.25，**默认 0.75 倍**（偏慢，便于初学者听清），用户可在设置中拖动调整。音频会话设为 `.playback + .mixWithOthers`，静音键打开时也能听到、且不打断用户正在播放的其他音频。连续答题时会打断上一条朗读，仅播报最新假名。注：此处“朗读读音”与表中的“音效（提示音）”是两件事，提示音仍为后续项。

需考虑：

- 支持 VoiceOver 读出假名和选项。
- 支持降低动态效果设置。
- 颜色反馈不能作为唯一反馈，需配合图标或文字。
- 读音选项字号足够大。
- 可设置左手模式或更大触控区域。
- 对色弱用户，正确/错误反馈可使用图形辅助。

> 验收补充（v1.2）：选项的对/错反馈除颜色外**必须**附带图标（✓ / ✗）与 VoiceOver 朗读值（“正确答案” / “你的选择，错误”），不得仅靠颜色区分（已在练习页实现）。假名表掌握状态目前仍以颜色为主，后续应补充图标/形状等非颜色提示（见 §26 后续项）。

> 深色模式约定（v1.2）：App 跟随系统浅色/深色外观，`AppTheme` 中所有颜色都通过 `UIColor` 动态 provider 提供浅/深两套取值（文字、页面背景、面板、分隔线、强调色），不得使用固定的 `Color.white` / 写死的浅色，以免深色模式下出现明暗不一致。

---

## 14. 统计与成长系统

### 14.1 MVP 统计指标

| 指标 | 显示位置 |
|---|---|
| 今日完成题数 | 首页 |
| 今日正确率 | 首页 / 结果页 |
| 连续学习天数 | 首页 |
| 总练习题数 | 统计页 |
| 已掌握假名数 | 首页 / 假名表 |
| 错题数量 | 错题本 |
| 平均反应时间 | 结果页 / 统计页 |

### 14.2 掌握状态展示

在假名表中，每个假名可以显示掌握状态：

| 状态 | 显示 |
|---|---|
| 未学习 | 灰色 |
| 学习中 | 浅色 |
| 易错 | 红色角标 |
| 基本掌握 | 蓝色或正常 |
| 已掌握 | 绿色 |

### 14.3 激励系统

MVP 可以保持轻量：

- 连续学习天数
- 今日完成进度
- 掌握假名数量
- 错题减少提示
- 每轮结束鼓励文案

不建议 MVP 做复杂等级、金币、商店等系统。

---

## 15. 后续可扩展模块规划

### 15.1 模块一：听音辨假名

用户听到发音，从四个假名中选择正确字符。

| 项目 | 说明 |
|---|---|
| 输入 | 音频 |
| 输出 | 用户选择假名 |
| 复用能力 | LearningItem、PracticeEngine、ReviewScheduler |
| 新增能力 | 音频播放、AudioQuestionView |

### 15.2 模块二：读音选假名

当前 MVP 是看假名选读音。这个模块反过来：看读音选假名。

示例：

题目：`ka`

选项：`か / た / な / は`

作用：加强双向记忆。

### 15.3 模块三：平假名片假名互转

示例：

题目：`あ`

选项：`ア / オ / カ / メ`

作用：帮助用户建立平片假名对应关系。

### 15.4 模块四：片假名易混淆专项

专门训练：

- シ / ツ
- ソ / ン
- ク / ケ
- フ / ワ / ウ

题型可继续使用滑动选择，也可使用点选。

### 15.5 模块五：N5 词汇

内容字段需要扩展：

- 日文单词
- 假名读音
- 中文释义
- 词性
- 例句
- 音频

题型：

- 看日文选中文
- 看中文选日文
- 听音选词
- 看假名选汉字

### 15.6 模块六：书写练习

后续可加入 Apple Pencil 或手指描写。

功能：

- 笔顺演示
- 描红练习
- 手写轨迹记录
- 简单评分

技术上需要新增：

- Canvas 绘制
- Stroke 数据
- 笔画顺序资源
- 轨迹相似度算法

### 15.7 模块七：自定义卡组

用户可以创建自己的内容包：

- 自定义假名组合
- 自定义词汇
- 自定义例句
- 导入 CSV / JSON
- 分享卡组

此模块依赖前面的通用内容模型。

### 15.8 模块八：账号与云同步

后续可支持：

- Apple 登录
- iCloud 同步
- 多设备学习进度同步
- 数据备份和恢复

MVP 阶段只需保证本地数据结构有 user_id，即使暂时只有本地匿名用户。

---

## 16. MVP 范围建议

### 16.1 必做功能

| 功能 | 优先级 |
|---|---|
| 平假名练习 | P0 |
| 片假名练习 | P0 |
| 平假名 + 片假名切换 | P0 |
| 中央假名卡片 | P0 |
| 上下左右四方向读音选项 | P0 |
| 滑动答题 | P0 |
| 正确绿色反馈 | P0 |
| 错误红色反馈 | P0 |
| 每日题量设置 | P0 |
| 错题记录 | P0 |
| 简单复习算法 | P0 |
| 结果页 | P0 |
| 假名表 | P1 |
| 错题本 | P1 |
| 基础统计 | P1 |
| 触感反馈 | P1 |
| 音效 | P2 |

### 16.2 MVP 暂缓功能

| 功能 | 原因 |
|---|---|
| 登录同步 | 开发成本较高，可后置 |
| 音频发音 | 可作为 v1.1 增强 |
| 手写评分 | 技术复杂，适合后续模块 |
| 词汇学习 | 等五十音核心体验验证后再做 |
| 社区卡组 | 需要内容审核和同步能力 |

### 16.3 MVP 成功标准

| 指标 | 目标 |
|---|---:|
| 首次练习开始时间 | 小于 10 秒 |
| 单题平均操作时间 | 小于 3 秒 |
| 一轮练习完成率 | 大于 70% |
| 次日回访率 | 作为早期核心观察指标 |
| 错题复习使用率 | 大于 30% |
| 用户是否理解玩法 | 新用户无需教程即可完成第一题 |

---

## 17. 验收标准

### 17.1 练习页验收

| 编号 | 验收项 | 标准 |
|---|---|---|
| A1 | 中央显示假名 | 每题显示一个平假名或片假名 |
| A2 | 四方向选项 | 上下左右各有一个读音 |
| A3 | 正确答案存在 | 四个选项中必须包含正确读音 |
| A4 | 无重复选项 | 同一题读音标签不能重复 |
| A5 | 滑动判断 | 上下左右方向判断准确 |
| A6 | 正确反馈 | 答对时绿色反馈 |
| A7 | 错误反馈 | 答错时红色反馈并显示正确答案 |
| A8 | 防连点 | 一题提交后不允许重复提交 |
| A9 | 自动下一题 | 反馈后进入下一题 |
| A10 | 进度显示 | 显示当前题号和总题数 |

### 17.2 错题系统验收

| 编号 | 验收项 | 标准 |
|---|---|---|
| B1 | 错题记录 | 答错后写入 attempt 记录 |
| B2 | 错误次数更新 | 对应 item 的 wrong_count +1 |
| B3 | 混淆记录 | selected_answer 写入 confusion_map |
| B4 | 本轮回收 | 答错假名稍后再次出现 |
| B5 | 复习提高 | 错误频率高的假名在后续练习中出现概率提高 |

### 17.3 设置验收

| 编号 | 验收项 | 标准 |
|---|---|---|
| C1 | 选择平假名 | 只出现平假名题目 |
| C2 | 选择片假名 | 只出现片假名题目 |
| C3 | 混合练习 | 平假名和片假名都可能出现 |
| C4 | 每日题量 | 按用户设置生成题目数量 |
| C5 | 每日新学 | 按用户设置引入新假名 |
| C6 | 设置持久化 | 重启 App 后设置仍保留 |

### 17.4 扩展性验收

| 编号 | 验收项 | 标准 |
|---|---|---|
| D1 | 数据包含 module_id | 所有进度和答题记录都能区分模块 |
| D2 | 题型可扩展 | 新增题型不需要重写 PracticeEngine |
| D3 | 内容可替换 | 假名内容来自 ContentProvider，而不是写死在 View 中 |
| D4 | 复习算法可替换 | ReviewScheduler 可以独立替换 |
| D5 | 统计可按模块查询 | StatsService 支持 module_id 过滤 |
| D6 | 路由支持模块 | 可跳转到指定 moduleId 的练习页 |

---

## 18. 风险与应对

### 18.1 用户记住方向，而不是记住读音

风险：如果某些读音总在固定方向，用户会形成方向记忆。

应对：

- 每题随机方向。
- 一轮内均衡正确方向。
- 错题复习时重新随机选项位置。

### 18.2 错题立即重复导致虚假掌握

风险：用户刚看过正确答案，马上再出同一题，可能只是短时记忆。

应对：

- 错题间隔 3-5 题后再出现。
- 连续两次答对后才暂时移出本轮错题队列。

### 18.3 罗马音重复导致无法判断

风险：`じ/ぢ`、`ず/づ` 在默认罗马音下可能显示相同标签。

应对：

- 同一题选项中禁止重复显示标签。
- 学习详情页说明特殊读音。
- 高级设置中可选择罗马音体系。

### 18.4 模块扩展导致代码混乱

风险：早期为了快，把五十音逻辑写死，后续很难加词汇和听力。

应对：

- MVP 就使用 module_id。
- 建立 PracticeQuestion、LearningItem、ReviewScheduler 抽象。
- 页面只依赖 PracticeEngine 输出的题目状态。

### 18.5 每日题量过高导致放弃

风险：用户初学时容易被大量内容劝退。

应对：

- 默认 60 题，但提供轻量 30 题。
- 如果连续未完成，主动建议降档。
- 错题太多时暂停新学。

---

## 19. 版本路线图

### v0.1 原型

目标：验证滑动玩法是否顺手。

功能：

- 固定假名数据
- 滑动答题
- 正误反馈
- 简单结果页

### v1.0 MVP

目标：完整可用的五十音训练 App。

功能：

- 平假名、片假名
- 今日练习
- 自由练习
- 每日题量设置
- 错题记录
- 简单复习算法
- 假名表
- 本地数据存储

### v1.1 强化复习

功能：

- 错题本详情
- 混淆专项
- 反应时间统计
- 更好的干扰项策略
- 音效和触感优化

### v1.2 音频与双向题型

功能：

- 发音音频
- 听音辨假名
- 看读音选假名
- 平片假名互转

### v2.0 模块中心

功能：

- 模块中心
- 内容包机制
- N5 词汇模块
- 通用 PracticeEngine 完整抽象

### v3.0 云同步与自定义内容

功能：

- 账号登录
- iCloud 或云端同步
- 自定义卡组
- 学习数据备份

---

## 20. 开发任务拆分建议

### 20.1 第一阶段：核心练习闭环

1. 建立假名基础数据。
2. 实现练习题生成。
3. 实现滑动卡片 UI。
4. 实现上下左右读音选项。
5. 实现正误判断。
6. 实现绿色 / 红色反馈。
7. 实现下一题流程。
8. 实现结果页。

### 20.2 第二阶段：数据与复习

1. 建立本地数据库。
2. 保存 PracticeAttempt。
3. 保存 UserItemProgress。
4. 实现错题回收队列。
5. 实现每日练习生成。
6. 实现错题本。
7. 实现基础统计。

### 20.3 第三阶段：设置与体验优化

1. 每日题量设置。
2. 每日新学数量设置。
3. 平假名 / 片假名 / 混合设置。
4. 音效开关。
5. 触感开关。
6. 动画细节优化。
7. 新用户引导。

### 20.4 第四阶段：扩展性重构与预留

1. 抽象 LearningModule。
2. 抽象 PracticeQuestion。
3. 抽象 ReviewScheduler。
4. 抽象 ContentProvider。
5. 所有数据表加入 module_id。
6. 路由支持 moduleId。
7. 统计支持按模块聚合。
8. 预留 Module Center 页面。

---

## 21. 关键产品决策

### 21.1 是否一开始就做平假名和片假名？

建议：**是**。

原因：用户明确需要平假名和片假名。但默认学习路径可以先平假名，再片假名，避免新用户负担过重。

### 21.2 是否默认混合平假名和片假名？

建议：**不默认混合**。

默认先让用户选择：

- 先学平假名
- 先学片假名
- 我想混合练习

新手默认推荐平假名。

### 21.3 是否显示完整五十音表？

建议：**显示，但不要作为主入口**。

主入口应是“开始练习”。五十音表用于查询和查看掌握状态。

### 21.4 是否在错误后立刻显示正确答案？

建议：**显示**。

因为五十音阶段的核心是建立对应关系，错误后必须给明确反馈。

### 21.5 是否强制每日打卡？

建议：**轻提醒，不强制**。

过强的打卡压力可能让用户放弃。可以显示连续学习天数，但不惩罚中断。

---

## 22. 示例：五十音模块 JSON 数据片段

```json
[
  {
    "id": "hiragana_a",
    "moduleId": "kana_basic",
    "itemType": "kana",
    "displayText": "あ",
    "primaryAnswer": "a",
    "alternativeAnswers": [],
    "tags": ["hiragana", "seion", "a_row"],
    "metadata": {
      "kanaType": "hiragana",
      "katakanaPair": "ア",
      "row": "あ行",
      "column": "あ段"
    },
    "contentVersion": "kana_basic_1.0.0"
  },
  {
    "id": "katakana_a",
    "moduleId": "kana_basic",
    "itemType": "kana",
    "displayText": "ア",
    "primaryAnswer": "a",
    "alternativeAnswers": [],
    "tags": ["katakana", "seion", "a_row"],
    "metadata": {
      "kanaType": "katakana",
      "hiraganaPair": "あ",
      "row": "ア行",
      "column": "ア段"
    },
    "contentVersion": "kana_basic_1.0.0"
  }
]
```

---

## 23. 示例：生成一道滑动题

输入内容：

```json
{
  "id": "hiragana_ka",
  "displayText": "か",
  "primaryAnswer": "ka"
}
```

生成题目：

```json
{
  "questionId": "q_001",
  "moduleId": "kana_basic",
  "itemId": "hiragana_ka",
  "questionType": "swipeKanaToReading",
  "prompt": {
    "type": "text",
    "value": "か"
  },
  "options": [
    { "id": "opt_1", "label": "mi", "value": "mi", "direction": "up" },
    { "id": "opt_2", "label": "ka", "value": "ka", "direction": "right" },
    { "id": "opt_3", "label": "so", "value": "so", "direction": "down" },
    { "id": "opt_4", "label": "nu", "value": "nu", "direction": "left" }
  ],
  "correctAnswerId": "opt_2"
}
```

用户向右滑动，系统判断正确。

---

## 24. 后续可以补充的文档

建议后续继续拆分以下文档，方便开发和迭代：

| 文档 | 用途 |
|---|---|
| UI 设计稿说明 | 给设计师和开发对齐页面细节 |
| 技术架构文档 | 详细定义模块、服务、数据库、路由 |
| 数据字典 | 列出所有表字段和枚举 |
| 内容包规范 | 规定 JSON / 音频 / 图片资源结构 |
| 算法说明文档 | 详细描述复习算法和错题权重 |
| 埋点文档 | 定义所有用户行为事件 |
| 测试用例文档 | 验收和回归测试使用 |

---

## 25. 总结

KanaSwipe 的核心不是做一个复杂的日语课程，而是先把“五十音识别”这件小事做到极致：打开即练、滑动选择、即时反馈、自动复习。

产品初期应聚焦：

1. 平假名和片假名识别。
2. 上下左右滑动选择读音。
3. 正误反馈足够明显。
4. 错题自动记录和复习。
5. 每日练习目标清晰。

同时，底层必须从第一版就考虑扩展性：

- 内容通过 LearningItem 管理。
- 题目通过 PracticeQuestion 管理。
- 模块通过 LearningModule 接入。
- 复习通过 ReviewScheduler 计算。
- 数据记录都包含 module_id。
- 统计和错题都能跨模块复用。

这样，未来无论加入听力、词汇、书写、语法还是自定义卡组，都可以在现有架构上自然扩展，而不是重写整个 App。

---

## 26. 实现现状与评审修订记录（v1.2）

本章记录首个 SwiftUI 实现版本与本文档的对照结果、本次代码评审中做出的设计决议、已修复的缺陷、已完成的改进，以及明确推迟项。整体结论：**代码忠实落地了 MVP（§16）与核心验收标准（§17），架构基本遵循了 §10/§11 的可扩展性约定**（`LearningModule` / `ContentProviding` / `QuestionGenerating` / `AnswerEvaluating` 协议族、可替换的 `ReviewScheduler`、贯穿所有记录的 `module_id`、完整的 `AppRoute` 模型）。

### 26.1 模块实现状态总览

| 能力 | 状态 | 说明 |
|---|---|---|
| 看假名滑动选读音（§4） | ✅ 已实现 | 支持滑动与点选两种输入，方向均衡 + 避免连续同向 |
| 正误反馈、错误显示正确答案（§4.3/§4.4） | ✅ 已实现 | 颜色 + 图标 + 文案 + 触感；正确 0.32s / 错误 0.9s |
| 今日 / 自由 / 错题练习（§5.1–§5.3） | ✅ 已实现 | 极速模式（§5.4）暂用自由分支占位，无限时 |
| 三档预设 + 自定义设置（§6） | ✅ 已实现 | 自定义配置会显示“自定义”提示 |
| 错题记录 / 掌握度 / 间隔重复（§7） | ✅ 已实现 | 等级制算法严格对应 §7.3 表 |
| 本轮错题回收（§7.4） | ✅ 已实现 | 间隔 4–6 题插入；上限 announcedTotal+12 |
| 干扰项策略（§8） | ✅ 已实现 | 混淆优先 → 同行 → 同段 → 随机，去重保证 3 个唯一项 |
| 首页 / 结果页 / 错题本 / 假名表 / 设置（§9） | ✅ 已实现 | 结果页含“掌握提升”与“调整今日目标” |
| 统计指标（§14.1） | ✅ 已实现 | 按 `module_id` 与练习范围过滤 |
| 本地数据存储（§11.1） | ✅ 已实现（UserDefaults） | 设置与学习数据分键存储；后续建议迁移 SwiftData |
| 朗读读音 + 语速（§13.3） | ✅ 已实现 | 划动后日语 TTS 朗读当前假名，可开关；语速 0.5–1.25 倍，默认 0.75 |
| 深色模式适配（§13.4） | ✅ 已实现 | `AppTheme` 全部颜色随系统浅色/深色自适应 |
| 极速模式限时（§5.4） | ✅ 已实现（迭代 R2） | 每题限时默认 3s（可设 2–5s），超时自动判错（无方向）、答对即下一题、不回收、结果页展示超时数 |
| 学习/卡片模式（§5.5） | ⏸ 部分 | 假名表详情页已呈现假名+读音+行列+平片对照；独立翻卡流程推迟 |
| 新用户引导（§6.2） | ✅ 已实现（迭代 R2） | `@AppStorage("hasCompletedOnboarding")` 三步引导；老用户（已有学习数据）跳过；设置可重置 |
| 浊音/半浊音/拗音、自由练习子范围（§5.2/§12.2） | ✅ 已实现（迭代 R5） | 内容包扩至 208 项（清音92/浊音40/半浊音10/拗音66）；`KanaGroup` + 设置“练习字符范围”，默认仅清音 |
| 声音反馈（§13.3） | ⏸ 推迟 | 待音频资源 |
| Feature Flag（§10.10）✅ R3 / 内容包（§10.9）✅ R4 / Module Center（§9.2）✅ R3 / 独立统计页 ✅ R7 | 已实现 | 统计页支持按模块/时间范围/练习模式，含 7 天趋势与高频混淆（§10.14） |

### 26.2 本次评审已修复的缺陷

| 级别 | 缺陷 | 位置 | 修复 |
|---|---|---|---|
| P0 | 首页统计跨假名类型泄漏，`已掌握` 计数可能超过总数（出现“92/46”） | `StatsService.snapshot` | 先用当前范围的 item id 集合过滤 `progress`，使各指标与 `totalItems` 同分母 |
| P0 | 错题回收插入题目后进度条/题号回退（“7/20 → 7/21”） | `PracticeViewModel` | 进度分母改为稳定的 `announcedTotal`，回收题视为附加题 |
| P0 | “继续”按钮与 0.9s 自动进入定时器竞态，可能一次跳两题 | `PracticeViewModel` | 自动进入改为可取消的 `DispatchWorkItem`，`advance()` 进入时取消挂起任务 |
| P1 | `已掌握` 与 `错题` 阈值重叠（≥4 与 <5），同一假名被双重计数 | `StatsService` / `UserItemProgress.status` | 统一为 `isMastered = masteryLevel >= 5`，两个桶互斥 |
| P1 | 假名表 `.mixed` 分支永不可达（picker 无混合项） | `KanaChartView` | 直接使用 `selectedScope` |
| P1 | 未实现的 `AppRoute` 静默回退到首页（`.sessionSummary` 会显示错误页面） | `ContentView` | 显式解析 `moduleId`，未开放路由显示“即将推出”占位 |

### 26.3 本次评审已完成的改进

- **练习流程与具体模块解耦**（§18.4 / §17.4 D2、D3）：`PracticeViewModel` / `PracticeView` 改为依赖 `any LearningModule`，不再硬编码 `KanaBasicModule`；新增协议方法 `item(withId:)` 与 `makeRecycleQuestion(...)`，练习层不再触碰 kana 专有方法或 `KanaPracticeScope`。
- **非颜色无障碍反馈**（§13.4）：选项对/错除颜色外附带 ✓/✗ 图标与 VoiceOver 朗读值。
- **结果页“掌握提升”与“调整今日目标”**（§9.5）。
- **假名表详情呈现平/片假名对照**（§5.5）。
- **朗读读音 + 语速调节**（§13.3）：划动后用日语语音（`AVSpeechSynthesizer` / `ja-JP`）朗读当前假名读音，无论对错都播报；设置项“朗读读音”默认开启，并可拖动调节朗读语速（0.5–1.25 倍，默认 0.75）。设置存档改为**容错解码**，新增字段不再导致旧设置整体重置。
- **深色模式适配**（§13.4）：`AppTheme` 的全部颜色改为按系统外观自适应（`UIColor` 动态 provider），修复了深色模式下“自定义面板仍是白色、系统背景却是黑色”的不一致问题。
- **设置页体验**：禁用态“声音反馈”改为“即将推出”信息行；自定义配置显示提示。
- **性能**：`KanaBasicModule` 内容在初始化时构建一次并建立 id 索引，`loadItems()/item(withId:)` 不再每次重建 92 条数据；`LocalLearningStore` 将设置与学习数据**分键存储**，调整设置不再重写不断增长的答题记录。
- **清理**：移除从未被读取的死字段 `PracticeContext.recentCorrectDirections`。

### 26.4 关键设计决议（口径统一）

1. **“已掌握”判定**：全局唯一来源 `UserItemProgress.isMastered = masteryLevel >= 5`（对齐 §7.3 等级 5）；“易错”与“已掌握”互斥，达 5 级优先显示已掌握。（更新见 §7.3）
2. **进度分母**：固定为本轮宣告题量，回收题为附加题，进度条永不回退。（更新见 §9.4）
3. **今日题目占比**：50/30/20 为目标而非硬约束，MVP 用相对权重实现。（更新见 §5.1）
4. **无障碍**：对/错反馈不得仅靠颜色。（更新见 §13.4）
5. **模块协议**：MVP 采用同步、非 throwing 协议且暂无 `makeReviewPlan`；async 化与 `makeReviewPlan` 列为接入内容包前的技术债。（更新见 §10.6）

### 26.5 加入第二个模块前的前置项（防止 §18.4 陷阱扩大）

- ✅（R3）落地 **Feature Flag**（§10.10）控制模块显隐与灰度：`FeatureFlags` + `ModuleRegistry`。
- ✅（R4）落地 **内容包 / ContentProvider 从 JSON 加载**（§10.9）：`ContentPackLoader` / `ContentService`，`KanaBasicModule` 优先内容包、失败回退，item_id 稳定。仍待：将 `LearningModule` 的 `loadContent/generateQuestions` 改为 `async throws`、补 `makeReviewPlan`（§10.6）——目前协议仍同步，接入远程内容时再迁移。
- ✅（R3）抽出 **Module Center 与模块注册表**（§9.2/§10.3）：`ModuleCenterView` 数据驱动，未开放模块显示“即将推出”。

### 26.6 后续建议（按优先级，尚未实现）

> 迭代进度（R1/R2）：以下若干项已完成，保留原文以便对照，完成项在行尾标注 ✅。完整轮次记录见仓库根目录 `DEV_PROGRESS.md`。

| 优先级 | 项 | 说明 |
|---|---|---|
| 高 | 单元测试 ✅（R1） | 已建 `Remember-JapaneseTests` target 与共享 scheme，41 个用例覆盖 `SimpleReviewScheduler`（等级/间隔/平均反应时间/混淆）、`KanaBasicModule`（干扰项去重、方向均衡、错题池）、`StatsService`（互斥/分母/连续天数）、`PracticeSettings` 持久化与容错解码、`PracticeViewModel`（进度分母、回收、极速）。`xcodebuild test` 可跑通 |
| 中 | 存储迁移 SwiftData/SQLite ✅（R17/R18） | 分两步落地：R17 抽 `SettingsPersisting`/`LearningDataPersisting`/`LearningDataMigrator`（业务层与 UserDefaults 解耦，行为零变化）；R18 `SwiftDataPersistence`（@Model 逐字段列映射 + 真增量写入，消除每题全量重编码风险），生产 `LocalLearningStore()` 首启自动从 UserDefaults 一次性迁移（源数据保留作回滚备份，迁移幂等），SwiftData 不可用时回退 UserDefaults。设置仍留 UserDefaults（体量小 + 已有容错解码）。关键可查询字段已建列，为按时间/题型统计维度（§10.14）预留 |
| 中 | 今日构成严格化 | 按 target 显式分配 50/30/20 名额，并定义“近期错题”的时间窗/准确率阈值（§5.1） |
| 中 | 浊音/半浊音/拗音内容 + 自由练习子范围 ✅（R5） + 易混淆专项 ✅（R6） | 内容包扩至 208 项、`KanaGroup` 子范围；易混淆专项基于 `kana_basic_confusion.json`，干扰项优先同组兄弟（§5.2/§12.2/§15.4） |
| 中 | `@Observable` 迁移 | `LocalLearningStore` / `PracticeViewModel` 从 `ObservableObject` 迁移到 iOS 17 `@Observable`，按属性精细失效；并将首页 `StatsService.snapshot` 结果在 `body` 内缓存一次后下传，减少重复计算 |
| 中 | 新用户引导（§6.2）✅（R2） | `@AppStorage("hasCompletedOnboarding")` 三步流程：欢迎 → 目标预设 → 练习范围；老用户跳过；设置可重置 |
| 低 | 极速模式限时（§5.4）✅（R2）、独立统计页 ✅（R7）、学习翻卡模式（§5.5） | 极速模式、统计页已落地；学习翻卡模式仍按路线图推进 |
| 低 | 假名表掌握状态补非颜色提示（§13.4）✅（R8） | 每格左上角状态 SF Symbol + 图例图标（`MasteryStatus.systemImage`）；“基本掌握”第 5 态仍可选 |
| 低 | `ReviewScheduler` 依赖注入 ✅（R1） | `PracticeViewModel.init` 已支持注入 `scheduler`/`dateProvider`/`advanceScheduler`，生产默认值不变，便于测试与算法 A/B（§10.13 / D4） |

### 26.7 稳定化审计记录（R9–R16）

> 功能冻结的审计轮：只修真实缺陷，不加新功能。全部细节见仓库根 `DEV_PROGRESS.md`。测试规模 76 → 101（全绿，执行 ~0.4s；3 次迭代 303 次执行零失败验证无 flake）。

**修复的缺陷**
- （R9）PDM 内部文档曾被同步根组打进 Debug/Release 产品包 → 移出 app 目录；5 条 MainActor 默认隔离下的 Swift 6 并发警告清零。
- （R10）极速超时把空串写入 `confusionMap`，下游可出现**空白选项**/空混淆展示 → 调度器源头修复 + 三处消费端过滤脏数据。
- （R12）设置解码单字段损坏会重置整份设置 → 逐字段 `try?` 容错。
- （R13）`StatsService.snapshot` 时钟不可注入，日界不可测 → 增加 `now` 参数（默认不变）。
- （R14）深色模式“继续”按钮白字白底不可读、`PrimaryActionButton` 固定白字在深色 tint 上对比不足 → 统一改 `AppTheme.page`；并以 WCAG 对比度单测固化（约定：**amber/mint 不得用作动作按钮背景**）。

**新增测试防线**：内容完整性（id/tag/metadata/ji-zu 标签唯一/混淆组有效性/兜底一致，R11）、状态机竞态序列（双提交/迟到超时/重复继续，R10）、统计边界（午夜/周窗口 cutoff/空态/超时口径，R13）、主题对比度（R14）。

**登记的技术债（有意接受）**：协议 async 化与 `makeReviewPlan`（接入远程内容前）、Home/Stats 等持有具体 `KanaBasicModule`（第二模块时再抽象）、`speedTimeLimit` 无上界钳制、首页 snapshot 每次 body 重算（随 `@Observable` 迁移一并处理）。~~UserDefaults 存储迁移（P10）~~ 已于 R17/R18 完成（SwiftData 后端 + 一次性迁移，见 §26.6）。

**工程约定（R18 起）**：常规测试入口为 `bash Scripts/test.sh`（默认 3 次迭代防 flake，R16 结论固化）；CI workflow 见 `.github/workflows/ci.yml`（R21 起需 Xcode 27.1+ / iOS 27.1 SDK，以支持 iPhone Duo 内屏；`Scripts/test.sh` 自动选择可用模拟器）。

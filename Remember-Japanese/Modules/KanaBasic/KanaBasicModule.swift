import Foundation

struct KanaBasicModule: LearningModule {
    let id = "kana_basic"
    let name = "五十音基础"
    let version = "1.0.0"
    let supportedQuestionTypes: [QuestionType] = [.swipeKanaToReading, .multipleChoice]

    // 内容在初始化时构建一次并建立索引，避免每次 loadItems()/item(withId:) 重新生成数据。
    private let allItems: [LearningItem]
    private let itemsById: [String: LearningItem]
    // 易混淆组（PDM §8.3 / §15.4）与“每个假名的同组兄弟 id”映射，用于易混淆专项与干扰项。
    private let confusionGroups: [ConfusionGroup]
    private let confusionSiblingsByItemId: [String: [String]]

    init() {
        // 优先从内容包 JSON 加载（PDM §10.9）；加载失败时回退到内置数据，保证 item_id 不变、离线可用。
        // 用闭包而非未应用方法引用：隔离方法的函数值转换会触发 Swift 6 并发警告。
        let items = ContentService.items(moduleId: "kana_basic", fallback: { Self.builtInItems() })
        self.allItems = items
        self.itemsById = Dictionary(uniqueKeysWithValues: items.map { ($0.id, $0) })

        let groups = ContentPackLoader.loadConfusionGroups(moduleId: "kana_basic")
        self.confusionGroups = groups
        self.confusionSiblingsByItemId = Self.buildSiblings(from: groups)
    }

    /// 每个 item → 同一混淆组内的其他 item id（跨其所属的所有组，去重）。
    private static func buildSiblings(from groups: [ConfusionGroup]) -> [String: [String]] {
        var map: [String: [String]] = [:]
        for group in groups {
            for id in group.itemIds {
                let others = group.itemIds.filter { $0 != id }
                map[id, default: []].append(contentsOf: others)
            }
        }
        return map.mapValues { ids in
            var seen = Set<String>()
            return ids.filter { seen.insert($0).inserted }
        }
    }

    /// 内置兜底内容：与内容包 `kana_basic_items.json` 完全一致（同 id / metadata / tags）。
    static func builtInItems() -> [LearningItem] {
        syllables.flatMap { syllable in
            [
                makeItem(syllable: syllable, kanaType: "hiragana"),
                makeItem(syllable: syllable, kanaType: "katakana")
            ]
        }
    }

    private static let syllables: [KanaSyllable] = [
        .init(row: "あ行", column: "あ段", hiragana: "あ", katakana: "ア", reading: "a"),
        .init(row: "あ行", column: "い段", hiragana: "い", katakana: "イ", reading: "i"),
        .init(row: "あ行", column: "う段", hiragana: "う", katakana: "ウ", reading: "u"),
        .init(row: "あ行", column: "え段", hiragana: "え", katakana: "エ", reading: "e"),
        .init(row: "あ行", column: "お段", hiragana: "お", katakana: "オ", reading: "o"),
        .init(row: "か行", column: "あ段", hiragana: "か", katakana: "カ", reading: "ka"),
        .init(row: "か行", column: "い段", hiragana: "き", katakana: "キ", reading: "ki"),
        .init(row: "か行", column: "う段", hiragana: "く", katakana: "ク", reading: "ku"),
        .init(row: "か行", column: "え段", hiragana: "け", katakana: "ケ", reading: "ke"),
        .init(row: "か行", column: "お段", hiragana: "こ", katakana: "コ", reading: "ko"),
        .init(row: "さ行", column: "あ段", hiragana: "さ", katakana: "サ", reading: "sa"),
        .init(row: "さ行", column: "い段", hiragana: "し", katakana: "シ", reading: "shi"),
        .init(row: "さ行", column: "う段", hiragana: "す", katakana: "ス", reading: "su"),
        .init(row: "さ行", column: "え段", hiragana: "せ", katakana: "セ", reading: "se"),
        .init(row: "さ行", column: "お段", hiragana: "そ", katakana: "ソ", reading: "so"),
        .init(row: "た行", column: "あ段", hiragana: "た", katakana: "タ", reading: "ta"),
        .init(row: "た行", column: "い段", hiragana: "ち", katakana: "チ", reading: "chi"),
        .init(row: "た行", column: "う段", hiragana: "つ", katakana: "ツ", reading: "tsu"),
        .init(row: "た行", column: "え段", hiragana: "て", katakana: "テ", reading: "te"),
        .init(row: "た行", column: "お段", hiragana: "と", katakana: "ト", reading: "to"),
        .init(row: "な行", column: "あ段", hiragana: "な", katakana: "ナ", reading: "na"),
        .init(row: "な行", column: "い段", hiragana: "に", katakana: "ニ", reading: "ni"),
        .init(row: "な行", column: "う段", hiragana: "ぬ", katakana: "ヌ", reading: "nu"),
        .init(row: "な行", column: "え段", hiragana: "ね", katakana: "ネ", reading: "ne"),
        .init(row: "な行", column: "お段", hiragana: "の", katakana: "ノ", reading: "no"),
        .init(row: "は行", column: "あ段", hiragana: "は", katakana: "ハ", reading: "ha"),
        .init(row: "は行", column: "い段", hiragana: "ひ", katakana: "ヒ", reading: "hi"),
        .init(row: "は行", column: "う段", hiragana: "ふ", katakana: "フ", reading: "fu"),
        .init(row: "は行", column: "え段", hiragana: "へ", katakana: "ヘ", reading: "he"),
        .init(row: "は行", column: "お段", hiragana: "ほ", katakana: "ホ", reading: "ho"),
        .init(row: "ま行", column: "あ段", hiragana: "ま", katakana: "マ", reading: "ma"),
        .init(row: "ま行", column: "い段", hiragana: "み", katakana: "ミ", reading: "mi"),
        .init(row: "ま行", column: "う段", hiragana: "む", katakana: "ム", reading: "mu"),
        .init(row: "ま行", column: "え段", hiragana: "め", katakana: "メ", reading: "me"),
        .init(row: "ま行", column: "お段", hiragana: "も", katakana: "モ", reading: "mo"),
        .init(row: "や行", column: "あ段", hiragana: "や", katakana: "ヤ", reading: "ya"),
        .init(row: "や行", column: "う段", hiragana: "ゆ", katakana: "ユ", reading: "yu"),
        .init(row: "や行", column: "お段", hiragana: "よ", katakana: "ヨ", reading: "yo"),
        .init(row: "ら行", column: "あ段", hiragana: "ら", katakana: "ラ", reading: "ra"),
        .init(row: "ら行", column: "い段", hiragana: "り", katakana: "リ", reading: "ri"),
        .init(row: "ら行", column: "う段", hiragana: "る", katakana: "ル", reading: "ru"),
        .init(row: "ら行", column: "え段", hiragana: "れ", katakana: "レ", reading: "re"),
        .init(row: "ら行", column: "お段", hiragana: "ろ", katakana: "ロ", reading: "ro"),
        .init(row: "わ行", column: "あ段", hiragana: "わ", katakana: "ワ", reading: "wa"),
        .init(row: "わ行", column: "お段", hiragana: "を", katakana: "ヲ", reading: "wo"),
        .init(row: "ん", column: "ん", hiragana: "ん", katakana: "ン", reading: "n")
    ]

    func loadItems() -> [LearningItem] {
        allItems
    }

    func generateQuestions(context: PracticeContext) -> [PracticeQuestion] {
        // 易混淆专项独立于普通分组筛选：从预设混淆组取题（PDM §15.4）。
        let items: [LearningItem]
        if context.sessionType == .confusion {
            items = confusionDrillItems(scope: context.settings.scope)
        } else {
            items = selectableItems(scope: context.settings.scope, groups: context.settings.kanaGroups)
        }
        guard !items.isEmpty else { return [] }

        let selectedItems = selectItems(items: items, context: context)
        var directionCounts = Dictionary(uniqueKeysWithValues: SwipeDirection.allCases.map { ($0, 0) })
        var previousCorrectDirection: SwipeDirection?

        return selectedItems.map { item in
            // 专项模式优先用“同组兄弟”的读音作干扰项，让选项正是最易混淆的那几个。
            let priority = context.sessionType == .confusion ? confusionSiblingReadings(for: item.id) : []
            let question = makeQuestion(
                for: item,
                allItems: items,
                progress: context.progressByItemId[item.id],
                directionCounts: directionCounts,
                previousCorrectDirection: previousCorrectDirection,
                priorityDistractors: priority
            )
            if let direction = question.correctDirection {
                directionCounts[direction, default: 0] += 1
                previousCorrectDirection = direction
            }
            return question
        }
    }

    /// 出现在任一预设混淆组、且符合当前假名类型（平/片）的假名。
    func confusionDrillItems(scope: KanaPracticeScope) -> [LearningItem] {
        let ids = Set(confusionGroups.flatMap(\.itemIds))
        return allItems.filter { ids.contains($0.id) && matchesScope($0, scope) }
    }

    /// 某假名在其所属混淆组内的兄弟读音（去重），用作专项干扰项。
    func confusionSiblingReadings(for itemId: String) -> [String] {
        (confusionSiblingsByItemId[itemId] ?? []).compactMap { itemsById[$0]?.primaryAnswer }
    }

    func evaluate(question: PracticeQuestion, answer: UserAnswer) -> EvaluationResult {
        let correctOption = question.correctOption
        let isCorrect = answer.selectedAnswerId == question.correctAnswerId

        return EvaluationResult(
            isCorrect: isCorrect,
            correctAnswer: correctOption?.value ?? "",
            selectedAnswer: answer.selectedAnswer,
            selectedDirection: answer.selectedDirection,
            correctDirection: question.correctDirection,
            responseTimeMs: answer.responseTimeMs
        )
    }

    func item(withId itemId: String) -> LearningItem? {
        itemsById[itemId]
    }

    /// 按假名类型（平/片/混合）与字符集分组（清音/浊音/半浊音/拗音）联合筛选（PDM §5.2）。
    func selectableItems(scope: KanaPracticeScope, groups: Set<KanaGroup>) -> [LearningItem] {
        let groupTags = Set(groups.map(\.tag))
        return allItems.filter { item in
            matchesScope(item, scope) && item.tags.contains(where: groupTags.contains)
        }
    }

    private func matchesScope(_ item: LearningItem, _ scope: KanaPracticeScope) -> Bool {
        switch scope {
        case .hiragana:
            return item.hasTag("hiragana")
        case .katakana:
            return item.hasTag("katakana")
        case .mixed:
            return true
        }
    }

    func makeQuestion(
        for item: LearningItem,
        allItems: [LearningItem]? = nil,
        progress: UserItemProgress? = nil,
        avoidDirection: SwipeDirection? = nil
    ) -> PracticeQuestion {
        makeQuestion(
            for: item,
            allItems: allItems ?? selectableItems(scope: .mixed, groups: Set(KanaGroup.allCases)),
            progress: progress,
            directionCounts: [:],
            previousCorrectDirection: avoidDirection
        )
    }

    func makeRecycleQuestion(
        for item: LearningItem,
        progress: UserItemProgress?,
        avoiding direction: SwipeDirection?,
        settings: PracticeSettings
    ) -> PracticeQuestion {
        makeQuestion(
            for: item,
            allItems: selectableItems(scope: settings.scope, groups: settings.kanaGroups),
            progress: progress,
            avoidDirection: direction
        )
    }

    private static func makeItem(syllable: KanaSyllable, kanaType: String) -> LearningItem {
        let isHiragana = kanaType == "hiragana"
        let display = isHiragana ? syllable.hiragana : syllable.katakana
        let pairKey = isHiragana ? "katakanaPair" : "hiraganaPair"
        let pairValue = isHiragana ? syllable.katakana : syllable.hiragana
        let prefix = isHiragana ? "hiragana" : "katakana"

        return LearningItem(
            id: "\(prefix)_\(syllable.reading)",
            moduleId: "kana_basic",
            itemType: .kana,
            displayText: display,
            primaryAnswer: syllable.reading,
            alternativeAnswers: [],
            tags: [kanaType, "seion", normalizedRow(syllable.row)],
            metadata: [
                "kanaType": kanaType,
                pairKey: pairValue,
                "row": syllable.row,
                "column": syllable.column
            ],
            contentVersion: "kana_basic_1.0.0"
        )
    }

    private func selectItems(items: [LearningItem], context: PracticeContext) -> [LearningItem] {
        let target = max(context.targetCount, 1)

        if context.sessionType == .mistake {
            let mistakes = items
                .filter { (context.progressByItemId[$0.id]?.wrongCount ?? 0) > 0 }
                .sorted { lhs, rhs in
                    let left = context.progressByItemId[lhs.id]
                    let right = context.progressByItemId[rhs.id]
                    return (left?.wrongCount ?? 0) > (right?.wrongCount ?? 0)
                }

            if !mistakes.isEmpty {
                return repeatedSelection(from: mistakes, count: target)
            }
        }

        if context.sessionType == .free || context.sessionType == .speed || context.sessionType == .confusion {
            return repeatedSelection(from: items.shuffled(), count: target)
        }

        let newItems = items
            .filter { context.progressByItemId[$0.id]?.seenCount ?? 0 == 0 }
            .prefix(max(context.settings.dailyNewCount, 0))

        let dueItems = items.filter { item in
            guard let progress = context.progressByItemId[item.id] else { return false }
            return progress.nextReviewAt ?? .distantPast <= context.now
        }

        let weakItems = items.filter { item in
            guard let progress = context.progressByItemId[item.id] else { return false }
            return progress.wrongCount > 0 || progress.masteryLevel <= 2
        }

        var pool: [LearningItem] = []
        pool.append(contentsOf: weighted(dueItems, repeatCount: 3))
        pool.append(contentsOf: weighted(weakItems, repeatCount: 2))
        pool.append(contentsOf: weighted(Array(newItems), repeatCount: 2))

        if pool.isEmpty {
            pool = Array(items.prefix(max(context.settings.dailyNewCount, 5)))
        }

        return repeatedSelection(from: pool.shuffled(), count: target)
    }

    private func repeatedSelection(from items: [LearningItem], count: Int) -> [LearningItem] {
        guard !items.isEmpty else { return [] }

        var result: [LearningItem] = []
        var cursor = 0
        let shuffled = items.shuffled()

        while result.count < count {
            result.append(shuffled[cursor % shuffled.count])
            cursor += 1
        }

        return result
    }

    private func weighted(_ items: [LearningItem], repeatCount: Int) -> [LearningItem] {
        guard repeatCount > 0 else { return [] }
        return items.flatMap { item in Array(repeating: item, count: repeatCount) }
    }

    private func makeQuestion(
        for item: LearningItem,
        allItems: [LearningItem],
        progress: UserItemProgress?,
        directionCounts: [SwipeDirection: Int],
        previousCorrectDirection: SwipeDirection?,
        priorityDistractors: [String] = []
    ) -> PracticeQuestion {
        let correctDirection = balancedDirection(
            counts: directionCounts,
            avoiding: previousCorrectDirection
        )
        let distractors = makeDistractors(
            for: item,
            allItems: allItems,
            progress: progress,
            priorityReadings: priorityDistractors
        )
        var remainingDirections = SwipeDirection.allCases.filter { $0 != correctDirection }.shuffled()

        let correct = AnswerOption(
            id: UUID().uuidString,
            label: item.primaryAnswer,
            value: item.primaryAnswer,
            direction: correctDirection
        )

        let otherOptions = distractors.map { answer in
            AnswerOption(
                id: UUID().uuidString,
                label: answer,
                value: answer,
                direction: remainingDirections.removeFirst()
            )
        }

        return PracticeQuestion(
            id: UUID().uuidString,
            moduleId: item.moduleId,
            itemId: item.id,
            questionType: .swipeKanaToReading,
            prompt: QuestionPrompt(type: .text, value: item.displayText),
            options: ([correct] + otherOptions).shuffled(),
            correctAnswerId: correct.id,
            metadata: item.metadata
        )
    }

    private func makeDistractors(
        for item: LearningItem,
        allItems: [LearningItem],
        progress: UserItemProgress?,
        priorityReadings: [String] = []
    ) -> [String] {
        var answers: [String] = []

        // 专项模式的同组兄弟读音优先（PDM §8.1 规则 5 的强化版）。
        answers.append(contentsOf: priorityReadings)

        // 过滤空键防御历史脏数据（早期超时曾把空串写入混淆表），空读音不能作为选项。
        let confused = progress?.confusionMap
            .filter { !$0.key.isEmpty && $0.key != item.primaryAnswer }
            .sorted { $0.value > $1.value }
            .map(\.key) ?? []
        answers.append(contentsOf: confused)

        let sameRow = allItems
            .filter {
                $0.id != item.id
                    && $0.primaryAnswer != item.primaryAnswer
                    && $0.metadata["row"] == item.metadata["row"]
            }
            .map(\.primaryAnswer)
        answers.append(contentsOf: sameRow.shuffled())

        let sameColumn = allItems
            .filter {
                $0.id != item.id
                    && $0.primaryAnswer != item.primaryAnswer
                    && $0.metadata["column"] == item.metadata["column"]
            }
            .map(\.primaryAnswer)
        answers.append(contentsOf: sameColumn.shuffled())

        let random = allItems
            .filter { $0.primaryAnswer != item.primaryAnswer }
            .map(\.primaryAnswer)
            .shuffled()
        answers.append(contentsOf: random)

        var unique: [String] = []
        for answer in answers where !unique.contains(answer) && answer != item.primaryAnswer {
            unique.append(answer)
            if unique.count == 3 {
                return unique
            }
        }

        return unique
    }

    private func balancedDirection(
        counts: [SwipeDirection: Int],
        avoiding previous: SwipeDirection?
    ) -> SwipeDirection {
        let directions = SwipeDirection.allCases
        guard !counts.isEmpty else {
            return directions.filter { $0 != previous }.randomElement() ?? directions.randomElement() ?? .down
        }

        let minCount = directions.map { counts[$0, default: 0] }.min() ?? 0
        var candidates = directions.filter { counts[$0, default: 0] == minCount }.shuffled()

        if candidates.count > 1, let previous, candidates.first == previous {
            candidates.removeFirst()
        }

        return candidates.first ?? directions.randomElement() ?? .down
    }

    private static func normalizedRow(_ row: String) -> String {
        row
            .replacingOccurrences(of: "行", with: "_row")
            .replacingOccurrences(of: "ん", with: "n_row")
    }
}

private struct KanaSyllable {
    let row: String
    let column: String
    let hiragana: String
    let katakana: String
    let reading: String
}

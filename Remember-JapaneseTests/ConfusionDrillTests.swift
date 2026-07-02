import XCTest
@testable import Remember_Japanese

/// 覆盖 PDM §8.3 / §15.4 易混淆专项：题池来自预设混淆组，干扰项优先同组兄弟。
final class ConfusionDrillTests: XCTestCase {
    private let module = KanaBasicModule()

    private func confusionContext(scope: KanaPracticeScope, target: Int = 40) -> PracticeContext {
        var settings = PracticeSettings()
        settings.scope = scope
        return PracticeContext(
            userId: "u",
            sessionType: .confusion,
            settings: settings,
            targetCount: target,
            now: Date(),
            progressByItemId: [:]
        )
    }

    func test_givenKatakanaScope_whenConfusionDrillItems_thenContainsShapeConfusables() {
        let ids = Set(module.confusionDrillItems(scope: .katakana).map(\.id))

        XCTAssertTrue(ids.isSuperset(of: ["katakana_shi", "katakana_tsu", "katakana_so", "katakana_n"]))
        XCTAssertTrue(ids.allSatisfy { $0.hasPrefix("katakana_") }, "片假名范围只含片假名")
    }

    func test_givenHiraganaScope_whenConfusionDrillItems_thenContainsShiChiTsu() {
        let ids = Set(module.confusionDrillItems(scope: .hiragana).map(\.id))
        XCTAssertTrue(ids.isSuperset(of: ["hiragana_shi", "hiragana_chi", "hiragana_tsu"]))
    }

    func test_givenConfusionSession_whenGenerate_thenAllQuestionsFromConfusionPool() {
        let questions = module.generateQuestions(context: confusionContext(scope: .katakana))
        let drillIds = Set(module.confusionDrillItems(scope: .katakana).map(\.id))

        XCTAssertFalse(questions.isEmpty)
        XCTAssertTrue(questions.allSatisfy { drillIds.contains($0.itemId) }, "专项只出混淆组假名")
    }

    func test_givenConfusionSession_whenShiQuestion_thenOptionsAreTheFourConfusables() throws {
        let questions = module.generateQuestions(context: confusionContext(scope: .katakana))
        let shi = try XCTUnwrap(
            questions.first { $0.itemId == "katakana_shi" },
            "题量 40、池仅 6 项，シ 必然出现"
        )

        XCTAssertEqual(Set(shi.options.map(\.value)), ["shi", "tsu", "so", "n"], "干扰项应正是同组的 ツ/ソ/ン")
        XCTAssertEqual(shi.options.count, 4)
    }

    func test_givenConfusionSession_whenGenerate_thenOptionsAlwaysFourAndUnique() {
        let questions = module.generateQuestions(context: confusionContext(scope: .hiragana))

        for q in questions {
            XCTAssertEqual(q.options.count, 4)
            XCTAssertEqual(Set(q.options.map(\.value)).count, 4, "\(q.itemId) 选项不重复")
        }
    }
}

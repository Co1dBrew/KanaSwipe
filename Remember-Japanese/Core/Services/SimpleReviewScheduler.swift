import Foundation

struct SimpleReviewScheduler: ReviewScheduler {
    func nextReview(
        progress: UserItemProgress,
        result: EvaluationResult,
        context: ReviewContext
    ) -> ReviewUpdate {
        var updated = progress
        let previousSeenCount = updated.seenCount

        updated.seenCount += 1
        updated.lastSeenAt = context.now

        if previousSeenCount == 0 {
            updated.averageResponseTimeMs = result.responseTimeMs
        } else {
            let weightedTotal = updated.averageResponseTimeMs * previousSeenCount + result.responseTimeMs
            updated.averageResponseTimeMs = weightedTotal / max(updated.seenCount, 1)
        }

        if result.isCorrect {
            updated.correctCount += 1
            updated.currentStreak += 1
            updated.wrongStreak = 0

            let fastBonus = result.responseTimeMs < 1_500 ? 18.0 : 12.0
            let slowPenalty = result.responseTimeMs > 3_000 ? 0.55 : 1.0
            updated.masteryScore = min(100, updated.masteryScore + fastBonus * slowPenalty)

            if result.responseTimeMs <= 3_000 || updated.currentStreak >= 2 {
                updated.masteryLevel = min(5, updated.masteryLevel + 1)
            }
        } else {
            updated.wrongCount += 1
            updated.wrongStreak += 1
            updated.currentStreak = 0
            updated.lastWrongAt = context.now
            updated.masteryScore = max(0, updated.masteryScore - 18)

            if updated.wrongStreak >= 2 {
                updated.masteryLevel = min(updated.masteryLevel, 1)
            } else if updated.masteryLevel >= 4 {
                updated.masteryLevel = 2
            } else {
                updated.masteryLevel = max(0, updated.masteryLevel - 1)
            }

            // 只记录真实选择的混淆读音：极速模式超时的 selectedAnswer 为空串，
            // 写入会污染混淆表（错题本徽标、统计页、干扰项都会出现空读音）。
            if !result.selectedAnswer.isEmpty, result.selectedAnswer != result.correctAnswer {
                updated.confusionMap[result.selectedAnswer, default: 0] += 1
            }
        }

        updated.intervalMinutes = intervalMinutes(for: updated.masteryLevel, isCorrect: result.isCorrect)
        updated.nextReviewAt = Calendar.current.date(
            byAdding: .minute,
            value: updated.intervalMinutes,
            to: context.now
        )

        return ReviewUpdate(progress: updated)
    }

    private func intervalMinutes(for masteryLevel: Int, isCorrect: Bool) -> Int {
        guard isCorrect else { return 0 }

        switch masteryLevel {
        case 0:
            return 0
        case 1:
            return 10
        case 2:
            return 24 * 60
        case 3:
            return 3 * 24 * 60
        case 4:
            return 7 * 24 * 60
        default:
            return 21 * 24 * 60
        }
    }
}

import Foundation
import Testing
@testable import NodeSeekCore

@Test func extremeBalancesAndQuotasKeepExactIntegerComparisons() throws {
    let progress = try #require(AccountLevel.progress(forCoins: .min))
    #expect(progress.remainingCoins == Int.min.magnitude + 100)
    #expect(progress.fraction == 0)
    for limit in [(1 << 53) + 1, Int.max] {
        let almost = DailyProgress.Quota(used: limit - 1, limit: limit)
        #expect(almost.remaining == 1)
        #expect(almost.fraction < 1)
        #expect(DailyProgress.Quota(used: limit, limit: limit).fraction == 1)
    }
}

@Test func accountLevelTiersFollowOfficialQuadraticFormula() {
    #expect(AccountLevel.tiers.map(\.level) == [0, 1, 2, 3, 4, 5, 6])
    #expect(AccountLevel.tiers.map(\.requiredCoins) == [0, 100, 400, 900, 1600, 2500, 3600])
    #expect(AccountLevel.requiredCoins(for: -3) == 0)
    #expect(AccountLevel.requiredCoins(for: 9) == 3600)
}

@Test(arguments: [(-1, 0), (0, 0), (99, 0), (100, 1), (399, 1), (400, 2),
                  (900, 3), (1600, 4), (2500, 5), (3599, 5), (3600, 6), (10_000, 6)])
func accountLevelUsesTheHighestTierTheBalanceReaches(coins: Int, level: Int) {
    #expect(AccountLevel.from(coins: coins) == level)
}

@Test func accountLevelProgressComputesFloorTargetRemainingAndFraction() throws {
    #expect(AccountLevel.progress(forCoins: nil) == nil)

    let negative = try #require(AccountLevel.progress(forCoins: -5))
    #expect(negative.level == 0)
    #expect(negative.currentFloor == 0)
    #expect(negative.nextLevel == 1)
    #expect(negative.nextTarget == 100)
    #expect(negative.remainingCoins == 105)
    #expect(negative.fraction == 0)
    #expect(!negative.isMaxLevel)

    let levelZeroHalf = try #require(AccountLevel.progress(forCoins: 50))
    #expect(levelZeroHalf.level == 0)
    #expect(levelZeroHalf.remainingCoins == 50)
    #expect(abs(levelZeroHalf.fraction - 0.5) < 1e-9)

    let exactLevelOne = try #require(AccountLevel.progress(forCoins: 100))
    #expect(exactLevelOne.level == 1)
    #expect(exactLevelOne.currentFloor == 100)
    #expect(exactLevelOne.nextLevel == 2)
    #expect(exactLevelOne.nextTarget == 400)
    #expect(exactLevelOne.remainingCoins == 300)
    #expect(exactLevelOne.fraction == 0)

    let midLevelThree = try #require(AccountLevel.progress(forCoins: 1280))
    #expect(midLevelThree.level == 3)
    #expect(midLevelThree.currentFloor == 900)
    #expect(midLevelThree.nextLevel == 4)
    #expect(midLevelThree.nextTarget == 1600)
    #expect(midLevelThree.remainingCoins == 320)
    #expect(abs(midLevelThree.fraction - 380.0 / 700.0) < 1e-9)
    #expect(!midLevelThree.isMaxLevel)

    let maxLevel = try #require(AccountLevel.progress(forCoins: 3600))
    #expect(maxLevel.level == 6)
    #expect(maxLevel.currentFloor == 3600)
    #expect(maxLevel.nextLevel == nil)
    #expect(maxLevel.nextTarget == nil)
    #expect(maxLevel.remainingCoins == nil)
    #expect(maxLevel.isMaxLevel)
    #expect(maxLevel.fraction == 1)

    let beyondMax = try #require(AccountLevel.progress(forCoins: 8200))
    #expect(beyondMax.level == 6)
    #expect(beyondMax.isMaxLevel)
    #expect(beyondMax.fraction == 1)
}

@Test func accountLevelProgressFormatsCompactAndAccessibilitySummaries() throws {
    let levelZero = try #require(AccountLevel.progress(forCoins: 0))
    #expect(levelZero.compactSummary == "Lv 0 · 还差 \((100).formatted())")
    #expect(levelZero.accessibilitySummary == "Lv 0，距离 Lv 1 还差 \((100).formatted()) 个鸡腿")

    let levelTwo = try #require(AccountLevel.progress(forCoins: 630))
    #expect(levelTwo.level == 2)
    #expect(levelTwo.compactSummary == "Lv 2 · 还差 \((270).formatted())")
    #expect(levelTwo.accessibilitySummary == "Lv 2，距离 Lv 3 还差 \((270).formatted()) 个鸡腿")

    let levelFive = try #require(AccountLevel.progress(forCoins: 2500))
    #expect(levelFive.level == 5)
    #expect(levelFive.compactSummary == "Lv 5 · 还差 \((1100).formatted())")
    #expect(levelFive.accessibilitySummary == "Lv 5，距离 Lv 6 还差 \((1100).formatted()) 个鸡腿")

    let maxLevel = try #require(AccountLevel.progress(forCoins: 3600))
    #expect(maxLevel.compactSummary == "Lv 6 · 已满级")
    #expect(maxLevel.accessibilitySummary == "Lv 6，已达最高等级")
}

@Test func dailyProgressDecodesAndClampsQuotasSafely() throws {
    let raw = #"""
    {
        "postBonusCount": 1,
        "maxPostBonusCount": 4,
        "commentBonusCount": 8,
        "maxCommentBonusCount": 20,
        "freeLikeUsed": 1,
        "maxFreeLike": 3
    }
    """#
    let decoded = try JSONDecoder().decode(DailyProgress.self, from: Data(raw.utf8))
    #expect(decoded.postBonus == DailyProgress.Quota(used: 1, limit: 4))
    #expect(decoded.postBonus.remaining == 3)
    #expect(!decoded.postBonus.isReached)
    #expect(abs(decoded.postBonus.fraction - 0.25) < 1e-9)

    #expect(decoded.commentBonus.remaining == 12)
    #expect(!decoded.commentBonus.isReached)
    #expect(abs(decoded.commentBonus.fraction - 0.4) < 1e-9)

    #expect(decoded.freeLike.remaining == 2)
    #expect(!decoded.freeLike.isReached)
    #expect(abs(decoded.freeLike.fraction - 1.0 / 3.0) < 1e-9)

    // A 0/0 quota (for instance Lv 0 free-like quota) is unavailable rather than completed.
    let zeroLimit = DailyProgress.Quota(used: 0, limit: 0)
    #expect(zeroLimit.remaining == 0)
    #expect(!zeroLimit.isReached)
    #expect(zeroLimit.fraction == 0)

    // Out-of-bounds values clamp without exceeding [0, 1].
    let overLimit = DailyProgress.Quota(used: 6, limit: 4)
    #expect(overLimit.remaining == 0)
    #expect(overLimit.isReached)
    #expect(overLimit.fraction == 1)

    let negativeInput = DailyProgress.Quota(used: -3, limit: 4)
    #expect(negativeInput.used == 0)
    #expect(negativeInput.remaining == 4)
    #expect(!negativeInput.isReached)
    #expect(negativeInput.fraction == 0)
}

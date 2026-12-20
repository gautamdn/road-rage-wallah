import XCTest
@testable import RoadRageWallah

final class ScoringAndRankTests: XCTestCase {
    func testDistanceAddsScoreScaledByCombo() {
        var scoring = RunScoring()
        scoring.addDistance(10)
        XCTAssertEqual(scoring.score, 20)
        scoring.collectPickup()
        XCTAssertEqual(scoring.combo, 2)
        scoring.addDistance(10)
        XCTAssertEqual(scoring.score, 140)
    }

    func testLunchRushDoublesMultiplier() {
        var scoring = RunScoring()
        scoring.lunchRushActive = true
        XCTAssertEqual(scoring.multiplier, 2)
        scoring.addDistance(5)
        XCTAssertEqual(scoring.score, 20)
    }

    func testResetComboReturnsToOne() {
        var scoring = RunScoring()
        scoring.collectPickup()
        scoring.collectPickup()
        XCTAssertEqual(scoring.combo, 3)
        scoring.resetCombo()
        XCTAssertEqual(scoring.combo, 1)
        XCTAssertEqual(scoring.bestCombo, 3)
    }

    func testMumbaiRankTitlesFollowScoreBands() {
        XCTAssertEqual(MumbaiRank.title(forScore: 0), "Dadar Rookie")
        XCTAssertEqual(MumbaiRank.title(forScore: 799), "Dadar Rookie")
        XCTAssertEqual(MumbaiRank.title(forScore: 800), "Bandra Hustler")
        XCTAssertEqual(MumbaiRank.title(forScore: 2199), "Bandra Hustler")
        XCTAssertEqual(MumbaiRank.title(forScore: 2200), "Lower Parel Pro")
        XCTAssertEqual(MumbaiRank.title(forScore: 4999), "Lower Parel Pro")
        XCTAssertEqual(MumbaiRank.title(forScore: 5000), "Churchgate Legend")
    }

    func testSpawnWeightsCoverEveryPickupKind() {
        let weights = DabbawalaSpawnWeights()
        XCTAssertGreaterThan(weights.total, 0)
        var seen = Set<MumbaiPickupKind>()
        for roll in 0..<weights.total {
            seen.insert(weights.kind(forRoll: roll))
        }
        XCTAssertEqual(seen.count, 7)
        XCTAssertTrue(seen.contains(.pothole))
        XCTAssertTrue(seen.contains(.cuttingChai))
        XCTAssertTrue(seen.contains(.lunchRush))
    }
}

import XCTest
@testable import RoadRageWallah

final class LocalLeaderboardServiceTests: XCTestCase {
    private var defaults: UserDefaults!
    private var service: LocalLeaderboardService!
    private let suiteName = "rrw.tests.leaderboard"

    override func setUp() {
        super.setUp()
        defaults = UserDefaults(suiteName: suiteName)
        defaults.removePersistentDomain(forName: suiteName)
        service = LocalLeaderboardService(defaults: defaults, storageKey: "entries", maxStored: 5)
    }

    override func tearDown() {
        defaults.removePersistentDomain(forName: suiteName)
        defaults = nil
        service = nil
        super.tearDown()
    }

    func testSubmitAndSortByScoreDescending() {
        service.submit(entry(name: "Asha", score: 400))
        service.submit(entry(name: "Ravi", score: 1200))
        service.submit(entry(name: "Meera", score: 800))

        let top = service.topEntries(modeId: DabbawalaDashMode.modeId, limit: 10)
        XCTAssertEqual(top.map(\.playerName), ["Ravi", "Meera", "Asha"])
        XCTAssertEqual(top.first?.rankTitle, "Bandra Hustler")
    }

    func testTopEntriesHonorsLimitAndModeFilter() {
        service.submit(entry(name: "Asha", score: 400, modeId: DabbawalaDashMode.modeId))
        service.submit(entry(name: "Ravi", score: 900, modeId: DabbawalaDashMode.modeId))
        service.submit(entry(name: "Other", score: 5000, modeId: "airport-sprint"))

        let top = service.topEntries(modeId: DabbawalaDashMode.modeId, limit: 1)
        XCTAssertEqual(top.count, 1)
        XCTAssertEqual(top.first?.playerName, "Ravi")
    }

    func testClearRemovesOnlyRequestedMode() {
        service.submit(entry(name: "Asha", score: 400, modeId: DabbawalaDashMode.modeId))
        service.submit(entry(name: "Kiran", score: 300, modeId: "airport-sprint"))
        service.clear(modeId: DabbawalaDashMode.modeId)

        XCTAssertTrue(service.topEntries(modeId: DabbawalaDashMode.modeId, limit: 5).isEmpty)
        XCTAssertEqual(service.topEntries(modeId: "airport-sprint", limit: 5).count, 1)
    }

    func testPersistenceSurvivesNewServiceInstance() {
        service.submit(entry(name: "Asha", score: 1500))
        let reloaded = LocalLeaderboardService(defaults: defaults, storageKey: "entries", maxStored: 5)
        let top = reloaded.topEntries(modeId: DabbawalaDashMode.modeId, limit: 5)
        XCTAssertEqual(top.count, 1)
        XCTAssertEqual(top.first?.playerName, "Asha")
        XCTAssertEqual(top.first?.score, 1500)
    }

    private func entry(name: String, score: Int, modeId: String = DabbawalaDashMode.modeId) -> LeaderboardEntry {
        LeaderboardEntry(
            playerName: name,
            score: score,
            distanceMeters: score / 2,
            tiffinsRemaining: 4,
            rankTitle: MumbaiRank.title(forScore: score),
            modeId: modeId
        )
    }
}

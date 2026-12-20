import XCTest
@testable import RoadRageWallah

final class LaneClampingTests: XCTestCase {
    func testClampLaneKeepsIndexInsideThreeLanes() {
        XCTAssertEqual(InputController.clampLane(-4), 0)
        XCTAssertEqual(InputController.clampLane(0), 0)
        XCTAssertEqual(InputController.clampLane(1), 1)
        XCTAssertEqual(InputController.clampLane(2), 2)
        XCTAssertEqual(InputController.clampLane(9), 2)
    }

    func testApplyLaneDeltaStopsAtRoadEdges() {
        XCTAssertEqual(InputController.applyLaneDelta(0, delta: -1), 0)
        XCTAssertEqual(InputController.applyLaneDelta(0, delta: 1), 1)
        XCTAssertEqual(InputController.applyLaneDelta(2, delta: 1), 2)
        XCTAssertEqual(InputController.applyLaneDelta(2, delta: -1), 1)
    }

    func testLaneXPlacesCenterLaneOnZero() {
        XCTAssertEqual(InputController.laneX(1), 0, accuracy: 0.0001)
        XCTAssertEqual(InputController.laneX(0), -InputController.laneSpacing, accuracy: 0.0001)
        XCTAssertEqual(InputController.laneX(2), InputController.laneSpacing, accuracy: 0.0001)
        XCTAssertEqual(InputController.laneX(-3), InputController.laneX(0), accuracy: 0.0001)
        XCTAssertEqual(InputController.laneX(8), InputController.laneX(2), accuracy: 0.0001)
    }

    func testInputQueueDrainsInOrder() {
        let input = InputController()
        input.enqueue(.swipeLeft)
        input.enqueue(.swipeUp)
        input.enqueue(.tap)
        XCTAssertEqual(input.drain(), [.swipeLeft, .swipeUp, .tap])
        XCTAssertTrue(input.drain().isEmpty)
    }
}

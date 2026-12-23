import XCTest
@testable import RoadRageWallah

final class RideFeelTests: XCTestCase {
    func testLaneMotionEasesInThenSettlesOnTarget() {
        var motion = LaneMotion(x: 0, targetX: 2.4)
        motion.update(deltaTime: 1.0 / 60.0)

        XCTAssertGreaterThan(motion.velocity, 0)
        XCTAssertLessThan(motion.x, 0.12, "Lane change should ease in rather than start at full sideways speed")

        var previousX = motion.x
        for _ in 0..<90 {
            motion.update(deltaTime: 1.0 / 60.0)
            XCTAssertGreaterThanOrEqual(motion.x, previousX - 0.02)
            previousX = motion.x
        }

        XCTAssertEqual(motion.x, 2.4, accuracy: 0.02)
        XCTAssertEqual(motion.velocity, 0, accuracy: 0.05)
    }

    func testSpeedSmootherRampsTowardBoostInsteadOfSnapping() {
        var smoother = SpeedSmoother(value: 13.5)
        let boosted: Float = 13.5 * 1.62
        smoother.update(toward: boosted, deltaTime: 1.0 / 60.0)
        XCTAssertGreaterThan(smoother.value, 13.5)
        XCTAssertLessThan(smoother.value, boosted)

        for _ in 0..<80 {
            smoother.update(toward: boosted, deltaTime: 1.0 / 60.0)
        }
        XCTAssertEqual(smoother.value, boosted, accuracy: 0.05)
    }

    func testCollisionUsesBikeWorldXRatherThanTargetLane() {
        let pickupX = InputController.laneX(1)
        XCTAssertTrue(
            CollisionMath.overlaps(
                bikeX: 0.1,
                bikeZ: 0,
                pickupX: pickupX,
                pickupZ: 0.2,
                halfWidth: 0.82,
                halfDepth: 1.05
            )
        )
        XCTAssertFalse(
            CollisionMath.overlaps(
                bikeX: 0.1,
                bikeZ: 0,
                pickupX: InputController.laneX(2),
                pickupZ: 0.2,
                halfWidth: 1.05,
                halfDepth: 1.7
            ),
            "A bike still near the center lane should not hit a taxi sitting in the right lane"
        )
        XCTAssertTrue(
            CollisionMath.overlaps(
                bikeX: 0.2,
                bikeZ: 0,
                pickupX: pickupX,
                pickupZ: 0.1,
                halfWidth: 0.82,
                halfDepth: 1.05
            ),
            "Leaving a lane should still collide with a hazard the bike is overlapping"
        )
    }

    func testSwipeClassifierReadsDirectionBeforeFingerLift() {
        XCTAssertEqual(SwipeClassifier.classify(dx: -30, dy: 4, threshold: 26), .swipeLeft)
        XCTAssertEqual(SwipeClassifier.classify(dx: 32, dy: -6, threshold: 26), .swipeRight)
        XCTAssertEqual(SwipeClassifier.classify(dx: 3, dy: -40, threshold: 26), .swipeUp)
        XCTAssertEqual(SwipeClassifier.classify(dx: -2, dy: 36, threshold: 26), .swipeDown)
        XCTAssertNil(SwipeClassifier.classify(dx: 8, dy: 6, threshold: 26))
    }
}

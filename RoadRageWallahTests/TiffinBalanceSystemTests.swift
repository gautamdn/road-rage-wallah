import XCTest
@testable import RoadRageWallah

final class TiffinBalanceSystemTests: XCTestCase {
    func testStartsStackedAndUpright() {
        let system = TiffinBalanceSystem()
        XCTAssertEqual(system.tiffinsRemaining, 4)
        XCTAssertEqual(system.tilt, 0, accuracy: 0.0001)
        XCTAssertEqual(system.normalizedWobble, 0, accuracy: 0.0001)
        XCTAssertEqual(system.signedNormalizedTilt, 0, accuracy: 0.0001)
        XCTAssertFalse(system.isWipedOut)
    }

    func testLaneChangeAddsAngularImpulse() {
        var system = TiffinBalanceSystem()
        system.applyLaneChange(direction: 1)
        XCTAssertGreaterThan(system.angularVelocity, 0)
        system.applyLaneChange(direction: -1)
        XCTAssertLessThan(system.angularVelocity, 1.42)
    }

    func testSteadyDampensTiltAndVelocity() {
        var system = TiffinBalanceSystem()
        system.applyPothole()
        system.update(deltaTime: 1.0 / 60.0)
        let tiltBefore = abs(system.tilt)
        let velocityBefore = abs(system.angularVelocity)
        system.steady()
        XCTAssertLessThan(abs(system.tilt), tiltBefore + 0.0001)
        XCTAssertLessThan(abs(system.angularVelocity), velocityBefore)
    }

    func testExceedingMaxTiltDropsATiffinAndResetsAngle() {
        var config = TiffinBalanceConfig()
        config.maxTilt = 0.2
        config.spring = 0
        config.damping = 0
        config.potholeImpulse = 8
        var system = TiffinBalanceSystem(config: config)
        system.applyPothole()
        for _ in 0..<20 {
            system.update(deltaTime: 1.0 / 30.0)
            if system.droppedThisStep {
                break
            }
        }
        XCTAssertEqual(system.tiffinsRemaining, 3)
        XCTAssertEqual(system.tilt, 0, accuracy: 0.0001)
        XCTAssertEqual(system.angularVelocity, 0, accuracy: 0.0001)
    }

    func testSignedTiltTracksLeanDirection() {
        var system = TiffinBalanceSystem()
        system.applyLaneChange(direction: 1)
        system.update(deltaTime: 1.0 / 60.0)
        XCTAssertGreaterThan(system.signedNormalizedTilt, 0)
        system.reset()
        system.applyLaneChange(direction: -1)
        system.update(deltaTime: 1.0 / 60.0)
        XCTAssertLessThan(system.signedNormalizedTilt, 0)
    }

    func testStabilizerRaisesDropThreshold() {
        var config = TiffinBalanceConfig()
        config.maxTilt = 0.3
        config.stabilizerMaxTiltBonus = 0.3
        var open = TiffinBalanceSystem(config: config)
        var locked = TiffinBalanceSystem(config: config)
        locked.stabilizerActive = true
        XCTAssertGreaterThan(locked.effectiveMaxTilt, open.effectiveMaxTilt)
        open.stabilizerActive = false
        XCTAssertEqual(open.effectiveMaxTilt, 0.3, accuracy: 0.0001)
        XCTAssertEqual(locked.effectiveMaxTilt, 0.6, accuracy: 0.0001)
    }

    func testResetRestoresStartingStack() {
        var system = TiffinBalanceSystem()
        system.applyPothole()
        system.tumbleForTestDrop()
        system.reset()
        XCTAssertEqual(system.tiffinsRemaining, 4)
        XCTAssertEqual(system.tilt, 0, accuracy: 0.0001)
        XCTAssertFalse(system.stabilizerActive)
    }
}

private extension TiffinBalanceSystem {
    mutating func tumbleForTestDrop() {
        applyPothole()
        applyPothole()
        for _ in 0..<40 {
            update(deltaTime: 1.0 / 30.0)
        }
    }
}

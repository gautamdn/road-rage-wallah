import XCTest
@testable import RoadRageWallah

final class NeighborhoodTests: XCTestCase {
    func testSpawnAndJunctionsSitOnTheStreetGrid() {
        XCTAssertTrue(NeighborhoodMap.isOnRoad(x: NeighborhoodMap.spawn.x, z: NeighborhoodMap.spawn.z))
        for junction in NeighborhoodMap.junctions {
            XCTAssertTrue(NeighborhoodMap.isOnRoad(x: junction.x, z: junction.z))
        }
        XCTAssertTrue(NeighborhoodMap.isOnRoad(x: NeighborhoodMap.gullyX, z: 20))
        XCTAssertFalse(NeighborhoodMap.isOnRoad(x: 20, z: 60))
        XCTAssertFalse(NeighborhoodMap.isOnRoad(x: 12, z: 20))
        for job in DeliveryQuest.neighborhoodJobs {
            XCTAssertTrue(NeighborhoodMap.isOnRoad(x: job.pickup.x, z: job.pickup.z), job.pickup.name)
            XCTAssertTrue(NeighborhoodMap.isOnRoad(x: job.dropoff.x, z: job.dropoff.z), job.dropoff.name)
        }
    }

    func testReleasedHeadingEasesBackTowardTheStreetAxis() {
        let assisted = NeighborhoodMap.assistHeading(0.28, deltaTime: 1.0 / 20.0)
        XCTAssertLessThan(abs(assisted), 0.28)
    }

    func testResolveMoveSlidesAlongTheCurbInsteadOfEnteringABlock() {
        let startX: Float = 0
        let startZ: Float = 20
        let resolved = NeighborhoodMap.resolveMove(fromX: startX, fromZ: startZ, toX: 12, toZ: 20)
        XCTAssertEqual(resolved.x, startX, accuracy: 0.001)
        XCTAssertEqual(resolved.z, startZ, accuracy: 0.001)

        let alongStreet = NeighborhoodMap.resolveMove(fromX: 0, fromZ: 20, toX: 0, toZ: 24)
        XCTAssertEqual(alongStreet.z, 24, accuracy: 0.001)
    }

    func testEveryJunctionPairHasAStreetRouteAndMostHaveAnAlternate() {
        let start = NeighborhoodJunction(x: 0, z: 80)
        let goal = NeighborhoodJunction(x: 80, z: 0)
        let path = NeighborhoodMap.route(from: start, to: goal)
        XCTAssertGreaterThanOrEqual(path.count, 5)
        XCTAssertEqual(path.first, start)
        XCTAssertEqual(path.last, goal)
        XCTAssertTrue(NeighborhoodMap.alternateRouteExists(from: start, to: goal))
        XCTAssertTrue(NeighborhoodMap.alternateRouteExists(from: NeighborhoodJunction(x: 0, z: 0), to: NeighborhoodJunction(x: 40, z: 0)))
    }

    func testOpenRideTurnsChangeHeadingAndStayOnRoad() {
        var ride = OpenRideMotion(x: 0, z: 40, heading: 0, speed: 11)
        for _ in 0..<18 {
            ride.update(steerAxis: 1, deltaTime: 1.0 / 60.0)
        }
        XCTAssertGreaterThan(ride.heading, 0.2)
        XCTAssertTrue(NeighborhoodMap.isOnRoad(x: ride.x, z: ride.z))
    }

    func testDeliveryQuestRequiresPickupThenDropoff() {
        var quest = DeliveryQuest()
        XCTAssertEqual(quest.currentStop?.kind, .pickup)
        XCTAssertEqual(quest.tryInteract(x: 70, z: 10), .none)

        let pickup = quest.currentStop!
        XCTAssertEqual(quest.tryInteract(x: pickup.x, z: pickup.z), .pickedUp(pickup.name))
        XCTAssertTrue(quest.carrying)
        XCTAssertEqual(quest.currentStop?.kind, .dropoff)

        let drop = quest.currentStop!
        XCTAssertEqual(quest.tryInteract(x: drop.x, z: drop.z), .delivered(drop.name))
        XCTAssertEqual(quest.completedCount, 1)
        XCTAssertFalse(quest.carrying)
    }

    func testHornNudgeRequiresATimedConeAhead() {
        XCTAssertTrue(
            HornMath.canNudge(bikeX: 0, bikeZ: 20, heading: 0, actorX: 0.4, actorZ: 15)
        )
        XCTAssertFalse(
            HornMath.canNudge(bikeX: 0, bikeZ: 20, heading: 0, actorX: 0, actorZ: 30)
        )
        XCTAssertFalse(
            HornMath.canNudge(bikeX: 0, bikeZ: 20, heading: 0, actorX: 6, actorZ: 20)
        )
    }

    func testTrafficLightStartsRedThenTurnsGreen() {
        var clock = TrafficLightClock()
        XCTAssertEqual(clock.phase, .red)
        clock.update(deltaTime: 5.6)
        XCTAssertEqual(clock.phase, .green)
        clock.update(deltaTime: 5.1)
        XCTAssertEqual(clock.phase, .red)
    }

    func testTurnImpulseLeansTheTiffinStack() {
        var system = TiffinBalanceSystem()
        system.applyTurn(steer: 1, speed: 12, deltaTime: 1.0 / 60.0)
        XCTAssertGreaterThan(system.angularVelocity, 0)
        system.applyTurn(steer: -1, speed: 12, deltaTime: 1.0 / 60.0)
        XCTAssertLessThan(system.angularVelocity, 0.72)
    }

    func testCatalogKeepsDashPlayableBesideTheNeighborhood() {
        XCTAssertNotNil(ModeCatalog.playableMode(id: DabbawalaDashMode.modeId))
        XCTAssertNotNil(ModeCatalog.playableMode(id: DabbawalaCircuitMode.modeId))
        XCTAssertTrue(ModeCatalog.isOpenRide(DabbawalaCircuitMode.modeId))
        XCTAssertFalse(ModeCatalog.isOpenRide(DabbawalaDashMode.modeId))
    }
}

import Foundation

struct NeighborhoodPoint: Equatable {
    var x: Float
    var z: Float
}

struct NeighborhoodJunction: Equatable, Hashable {
    var x: Float
    var z: Float
}

/// Compact Mumbai street grid: three east-west streets, three north-south streets,
/// and one narrow gully that opens a second route through the south-west block.
enum NeighborhoodMap {
    static let streetsX: [Float] = [0, 40, 80]
    static let streetsZ: [Float] = [0, 40, 80]
    static let roadHalfWidth: Float = 4.7
    static let gullyX: Float = 20
    static let gullyHalfWidth: Float = 2.15
    static let gullyMinZ: Float = 0
    static let gullyMaxZ: Float = 40
    static let minBound: Float = -7
    static let maxBound: Float = 87
    static let spawn = NeighborhoodPoint(x: 0, z: 74)
    static let spawnHeading: Float = 0

    static var junctions: [NeighborhoodJunction] {
        streetsX.flatMap { x in
            streetsZ.map { z in NeighborhoodJunction(x: x, z: z) }
        }
    }

    static func isOnRoad(x: Float, z: Float) -> Bool {
        guard x >= minBound, x <= maxBound, z >= minBound, z <= maxBound else {
            return false
        }
        for streetX in streetsX where abs(x - streetX) <= roadHalfWidth {
            return true
        }
        for streetZ in streetsZ where abs(z - streetZ) <= roadHalfWidth {
            return true
        }
        if abs(x - gullyX) <= gullyHalfWidth, z >= gullyMinZ - 0.4, z <= gullyMaxZ + 0.4 {
            return true
        }
        return false
    }

    /// Keep the rider on asphalt. If a step would leave the street, slide along the curb.
    static func resolveMove(fromX: Float, fromZ: Float, toX: Float, toZ: Float) -> NeighborhoodPoint {
        if isOnRoad(x: toX, z: toZ) {
            return NeighborhoodPoint(x: toX, z: toZ)
        }
        if isOnRoad(x: toX, z: fromZ) {
            return NeighborhoodPoint(x: toX, z: fromZ)
        }
        if isOnRoad(x: fromX, z: toZ) {
            return NeighborhoodPoint(x: fromX, z: toZ)
        }
        return NeighborhoodPoint(x: fromX, z: fromZ)
    }

    static func nearestJunction(x: Float, z: Float) -> NeighborhoodJunction {
        junctions.min { lhs, rhs in
            hypot(lhs.x - x, lhs.z - z) < hypot(rhs.x - x, rhs.z - z)
        } ?? NeighborhoodJunction(x: 0, z: 0)
    }

    static func connectedJunctions(from junction: NeighborhoodJunction) -> [NeighborhoodJunction] {
        junctions.filter { other in
            guard other != junction else { return false }
            let sameX = abs(other.x - junction.x) < 0.01
            let sameZ = abs(other.z - junction.z) < 0.01
            let adjacentX = streetsX.contains { abs($0 - junction.x) < 0.01 }
                && streetsX.contains { abs($0 - other.x) < 0.01 }
                && abs(other.x - junction.x) == 40
            let adjacentZ = streetsZ.contains { abs($0 - junction.z) < 0.01 }
                && streetsZ.contains { abs($0 - other.z) < 0.01 }
                && abs(other.z - junction.z) == 40
            return (sameX && adjacentZ) || (sameZ && adjacentX)
        }
    }

    /// Shortest junction-to-junction path. Used to prove two stops have more than one street route.
    static func route(from start: NeighborhoodJunction, to goal: NeighborhoodJunction) -> [NeighborhoodJunction] {
        if start == goal { return [start] }
        var queue: [NeighborhoodJunction] = [start]
        var cameFrom: [NeighborhoodJunction: NeighborhoodJunction] = [:]
        var seen: Set<NeighborhoodJunction> = [start]
        while !queue.isEmpty {
            let current = queue.removeFirst()
            for next in connectedJunctions(from: current) where !seen.contains(next) {
                seen.insert(next)
                cameFrom[next] = current
                if next == goal {
                    var path = [goal]
                    var cursor = goal
                    while let previous = cameFrom[cursor] {
                        path.append(previous)
                        cursor = previous
                    }
                    return path.reversed()
                }
                queue.append(next)
            }
        }
        return []
    }

    static func alternateRouteExists(from start: NeighborhoodJunction, to goal: NeighborhoodJunction) -> Bool {
        let shortest = route(from: start, to: goal)
        guard shortest.count >= 2 else { return false }
        let blockedHop = shortest[1]
        var queue: [NeighborhoodJunction] = [start]
        var seen: Set<NeighborhoodJunction> = [start]
        while !queue.isEmpty {
            let current = queue.removeFirst()
            for next in connectedJunctions(from: current) {
                if current == start, next == blockedHop { continue }
                if next == goal { return true }
                if !seen.contains(next) {
                    seen.insert(next)
                    queue.append(next)
                }
            }
        }
        return false
    }

    static func headingToward(fromX: Float, fromZ: Float, toX: Float, toZ: Float) -> Float {
        atan2(toX - fromX, -(toZ - fromZ))
    }

    /// Ease a released heading toward the nearest street axis so the rider stays on the grid.
    static func assistHeading(_ heading: Float, deltaTime: Float) -> Float {
        let axes: [Float] = [0, .pi / 2, .pi, -.pi / 2]
        let nearest = axes.min { abs(wrapAngle($0 - heading)) < abs(wrapAngle($1 - heading)) } ?? heading
        let delta = wrapAngle(nearest - heading)
        guard abs(delta) < 0.42 else { return heading }
        return wrapAngle(heading + delta * min(1, deltaTime * 4.2))
    }

    static func wrapAngle(_ angle: Float) -> Float {
        var value = angle
        while value > Float.pi { value -= Float.pi * 2 }
        while value < -Float.pi { value += Float.pi * 2 }
        return value
    }

    static func distance(fromX: Float, fromZ: Float, toX: Float, toZ: Float) -> Float {
        hypot(toX - fromX, toZ - fromZ)
    }
}

/// Bicycle pose for the open neighborhood. Heading 0 faces -Z, matching Dabbawala Dash.
struct OpenRideMotion: Equatable {
    var x: Float
    var z: Float
    var heading: Float
    var speed: Float
    var steer: Float = 0
    var turnRate: Float = 1.85

    mutating func update(steerAxis: Float, deltaTime: Float) {
        let dt = min(max(deltaTime, 0), 1.0 / 20.0)
        let targetSteer = max(-1, min(1, steerAxis))
        steer += (targetSteer - steer) * min(1, dt * 10)
        heading = NeighborhoodMap.wrapAngle(heading + steer * turnRate * dt * max(speed / 10, 0.35))
        if abs(steer) < 0.12 {
            heading = NeighborhoodMap.assistHeading(heading, deltaTime: dt)
        }
        let nextX = x + sin(heading) * speed * dt
        let nextZ = z - cos(heading) * speed * dt
        let resolved = NeighborhoodMap.resolveMove(fromX: x, fromZ: z, toX: nextX, toZ: nextZ)
        x = resolved.x
        z = resolved.z
    }
}

enum HornMath {
    static let range: Float = 7.2
    static let coneRadians: Float = 0.72

    /// True when an actor is ahead of the rider and close enough for a timed horn.
    static func canNudge(
        bikeX: Float,
        bikeZ: Float,
        heading: Float,
        actorX: Float,
        actorZ: Float,
        range: Float = range,
        coneRadians: Float = coneRadians
    ) -> Bool {
        let dx = actorX - bikeX
        let dz = actorZ - bikeZ
        let distance = hypot(dx, dz)
        guard distance > 0.4, distance <= range else { return false }
        let bearing = atan2(dx, -dz)
        let delta = abs(NeighborhoodMap.wrapAngle(bearing - heading))
        return delta <= coneRadians
    }
}

enum DeliveryStopKind: Equatable {
    case pickup
    case dropoff
}

struct DeliveryStop: Equatable {
    var name: String
    var x: Float
    var z: Float
    var kind: DeliveryStopKind
}

struct DeliveryJob: Equatable {
    var pickup: DeliveryStop
    var dropoff: DeliveryStop
}

enum DeliveryEvent: Equatable {
    case pickedUp(String)
    case delivered(String)
    case finished
    case none
}

/// Sequential lunch jobs. Each pickup can be reached, then its drop-off, by more than one street route.
struct DeliveryQuest: Equatable {
    private(set) var jobs: [DeliveryJob]
    private(set) var jobIndex: Int = 0
    private(set) var carrying: Bool = false
    private(set) var completedCount: Int = 0
    var interactRadius: Float = 5.1

    init(jobs: [DeliveryJob] = DeliveryQuest.neighborhoodJobs) {
        self.jobs = jobs
    }

    static let neighborhoodJobs: [DeliveryJob] = [
        DeliveryJob(
            pickup: DeliveryStop(name: "CST TIFFIN", x: 2.4, z: 62, kind: .pickup),
            dropoff: DeliveryStop(name: "KYANI & CO", x: 36.8, z: 1.6, kind: .dropoff)
        ),
        DeliveryJob(
            pickup: DeliveryStop(name: "DADAR MART", x: 41.6, z: 18, kind: .pickup),
            dropoff: DeliveryStop(name: "REGAL CINEMA", x: 2.2, z: 18, kind: .dropoff)
        ),
        DeliveryJob(
            pickup: DeliveryStop(name: "IRANI CAFE", x: 78.2, z: 41.8, kind: .pickup),
            dropoff: DeliveryStop(name: "LEOPOLD", x: 41.8, z: 78.2, kind: .dropoff)
        ),
        DeliveryJob(
            pickup: DeliveryStop(name: "BANDRA BOOKS", x: 2.2, z: 37.4, kind: .pickup),
            dropoff: DeliveryStop(name: "PAREL PRESS", x: 78.2, z: 1.8, kind: .dropoff)
        )
    ]

    var isComplete: Bool {
        jobIndex >= jobs.count
    }

    var currentStop: DeliveryStop? {
        guard jobIndex < jobs.count else { return nil }
        return carrying ? jobs[jobIndex].dropoff : jobs[jobIndex].pickup
    }

    var objectiveTitle: String {
        guard let stop = currentStop else { return "LUNCH DELIVERED" }
        return carrying ? "DROP AT \(stop.name)" : "PICK UP AT \(stop.name)"
    }

    mutating func reset() {
        jobIndex = 0
        carrying = false
        completedCount = 0
    }

    mutating func tryInteract(x: Float, z: Float) -> DeliveryEvent {
        guard let stop = currentStop else { return .none }
        let distance = NeighborhoodMap.distance(fromX: x, fromZ: z, toX: stop.x, toZ: stop.z)
        guard distance <= interactRadius else { return .none }
        if carrying {
            carrying = false
            completedCount += 1
            jobIndex += 1
            if isComplete {
                return .finished
            }
            return .delivered(stop.name)
        }
        carrying = true
        return .pickedUp(stop.name)
    }
}

enum TrafficLightPhase: Equatable {
    case red
    case green
}

/// One junction light used for the optional red-light sprint.
struct TrafficLightClock: Equatable {
    var elapsed: Float = 0
    var redDuration: Float = 5.5
    var greenDuration: Float = 5.0

    var cycle: Float { redDuration + greenDuration }

    var phase: TrafficLightPhase {
        elapsed.truncatingRemainder(dividingBy: max(cycle, 0.1)) < redDuration ? .red : .green
    }

    mutating func update(deltaTime: Float) {
        elapsed += max(deltaTime, 0)
    }

    mutating func reset() {
        elapsed = 0
    }
}

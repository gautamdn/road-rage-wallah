import Foundation

enum GameInput: Equatable {
    case swipeLeft
    case swipeRight
    case swipeUp
    case swipeDown
    case tap
}

/// Thread-safe lane math and gesture queue shared by SwiftUI and the SceneKit loop.
final class InputController {
    static let laneCount = 3
    static let laneSpacing: Float = 2.4

    private var queue: [GameInput] = []
    private let lock = NSLock()

    func enqueue(_ input: GameInput) {
        lock.lock()
        queue.append(input)
        lock.unlock()
    }

    func drain() -> [GameInput] {
        lock.lock()
        let events = queue
        queue.removeAll(keepingCapacity: true)
        lock.unlock()
        return events
    }

    func reset() {
        lock.lock()
        queue.removeAll()
        lock.unlock()
    }

    /// Keep a lane index inside `0 ..< laneCount`.
    static func clampLane(_ lane: Int, count: Int = laneCount) -> Int {
        let upper = max(count - 1, 0)
        return min(max(lane, 0), upper)
    }

    /// World-space X for a lane. Lane 0 is left, lane 1 is center, lane 2 is right.
    static func laneX(_ lane: Int, spacing: Float = laneSpacing, count: Int = laneCount) -> Float {
        let clamped = clampLane(lane, count: count)
        let center = Float(count - 1) / 2
        return (Float(clamped) - center) * spacing
    }

    static func applyLaneDelta(_ lane: Int, delta: Int, count: Int = laneCount) -> Int {
        clampLane(lane + delta, count: count)
    }
}

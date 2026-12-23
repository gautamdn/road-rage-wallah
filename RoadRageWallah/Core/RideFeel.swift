import CoreGraphics
import Foundation

/// Critically-ish damped spring so a lane change eases in, carries speed, then settles.
struct LaneMotion: Equatable {
    var x: Float
    var velocity: Float = 0
    var targetX: Float
    var stiffness: Float = 52
    var damping: Float = 13.2

    mutating func reset(x: Float) {
        self.x = x
        targetX = x
        velocity = 0
    }

    mutating func update(deltaTime: Float) {
        let dt = min(max(deltaTime, 0), 1.0 / 20.0)
        let acceleration = (targetX - x) * stiffness - velocity * damping
        velocity += acceleration * dt
        x += velocity * dt

        if abs(targetX - x) < 0.002, abs(velocity) < 0.02 {
            x = targetX
            velocity = 0
        }
    }
}

/// Exponential approach so boost and puddle slowdowns ramp instead of snapping.
struct SpeedSmoother: Equatable {
    var value: Float
    var responsiveness: Float = 5.4

    mutating func reset(_ value: Float) {
        self.value = value
    }

    mutating func update(toward target: Float, deltaTime: Float) {
        let dt = min(max(deltaTime, 0), 1.0 / 20.0)
        let blend = 1 - exp(-responsiveness * dt)
        value += (target - value) * blend
    }
}

enum CollisionMath {
    /// True when the bike's current world X overlaps a pickup, independent of the target lane.
    static func overlaps(
        bikeX: Float,
        bikeZ: Float,
        pickupX: Float,
        pickupZ: Float,
        halfWidth: Float,
        halfDepth: Float
    ) -> Bool {
        abs(pickupX - bikeX) < halfWidth && abs(pickupZ - bikeZ) < halfDepth
    }
}

enum SwipeClassifier {
    static let distanceThreshold: CGFloat = 26
    static let flickThreshold: CGFloat = 380

    /// Classify a pan translation or flick velocity. UIKit Y grows downward, so a swipe up is negative Y.
    static func classify(dx: CGFloat, dy: CGFloat, threshold: CGFloat) -> GameInput? {
        let ax = abs(dx)
        let ay = abs(dy)
        guard max(ax, ay) >= threshold else { return nil }
        if ax > ay {
            return dx < 0 ? .swipeLeft : .swipeRight
        }
        return dy < 0 ? .swipeUp : .swipeDown
    }
}

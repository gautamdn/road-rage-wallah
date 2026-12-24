import Foundation

struct TiffinBalanceConfig: Equatable {
    var startingTiffins: Int = 4
    var maxTilt: Float = 0.52
    var spring: Float = 7.4
    var damping: Float = 3.0
    var laneImpulse: Float = 1.42
    var turnImpulse: Float = 1.18
    var potholeImpulse: Float = 1.95
    var puddleImpulse: Float = 1.18
    var steadyTiltFactor: Float = 0.62
    var steadyVelocityFactor: Float = 0.22
    var stabilizerDampingBonus: Float = 4.4
    var stabilizerMaxTiltBonus: Float = 0.20
    var stabilizerImpulseScale: Float = 0.32
}

/// Angular wobble for the stacked dabbas. Lane swerves and potholes add impulse;
/// swipe-down dampens the stack. Crossing max tilt drops one tiffin.
struct TiffinBalanceSystem: Equatable {
    private(set) var tilt: Float = 0
    private(set) var angularVelocity: Float = 0
    private(set) var tiffinsRemaining: Int
    private(set) var droppedThisStep: Bool = false
    var stabilizerActive: Bool = false
    var config: TiffinBalanceConfig

    init(config: TiffinBalanceConfig = TiffinBalanceConfig()) {
        self.config = config
        self.tiffinsRemaining = config.startingTiffins
    }

    var effectiveMaxTilt: Float {
        config.maxTilt + (stabilizerActive ? config.stabilizerMaxTiltBonus : 0)
    }

    /// 0 = perfectly stacked, 1 = about to spill.
    var normalizedWobble: Float {
        let maxTilt = max(effectiveMaxTilt, 0.0001)
        return min(1, abs(tilt) / maxTilt)
    }

    /// -1 = full left lean, 0 = stacked, +1 = full right lean.
    var signedNormalizedTilt: Float {
        let maxTilt = max(effectiveMaxTilt, 0.0001)
        return max(-1, min(1, tilt / maxTilt))
    }

    var isWipedOut: Bool {
        tiffinsRemaining <= 0
    }

    mutating func reset() {
        tilt = 0
        angularVelocity = 0
        tiffinsRemaining = config.startingTiffins
        droppedThisStep = false
        stabilizerActive = false
    }

    mutating func update(deltaTime: Float) {
        droppedThisStep = false
        let dt = min(max(deltaTime, 0), 1.0 / 20.0)
        let damping = config.damping + (stabilizerActive ? config.stabilizerDampingBonus : 0)
        let acceleration = (-config.spring * tilt) - (damping * angularVelocity)
        angularVelocity += acceleration * dt
        tilt += angularVelocity * dt

        if abs(tilt) >= effectiveMaxTilt, tiffinsRemaining > 0 {
            tiffinsRemaining -= 1
            droppedThisStep = true
            tilt = 0
            angularVelocity = 0
        }
    }

    mutating func applyLaneChange(direction: Int) {
        guard direction != 0 else { return }
        let sign: Float = direction > 0 ? 1 : -1
        angularVelocity += sign * scaledImpulse(config.laneImpulse)
    }

    /// Continuous lean from a free-steer turn. Positive steer is a right-hand turn.
    mutating func applyTurn(steer: Float, speed: Float, deltaTime: Float) {
        let dt = min(max(deltaTime, 0), 1.0 / 20.0)
        let intensity = max(-1, min(1, steer)) * min(max(speed, 0) / 12.0, 1.6)
        angularVelocity += intensity * scaledImpulse(config.turnImpulse) * dt * 7.4
    }

    mutating func applyPothole() {
        let sign: Float = angularVelocity >= 0 ? 1 : -1
        angularVelocity += sign * scaledImpulse(config.potholeImpulse)
        tilt += sign * 0.08
    }

    mutating func applyPuddle() {
        let sign: Float = tilt >= 0 ? 1 : -1
        angularVelocity += sign * scaledImpulse(config.puddleImpulse)
    }

    mutating func steady() {
        tilt *= config.steadyTiltFactor
        angularVelocity *= config.steadyVelocityFactor
    }

    private func scaledImpulse(_ impulse: Float) -> Float {
        stabilizerActive ? impulse * config.stabilizerImpulseScale : impulse
    }
}

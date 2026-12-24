import Foundation
import SceneKit
import SwiftUI
import UIKit

enum MumbaiRank {
    static func title(forScore score: Int) -> String {
        switch score {
        case ..<800:
            return "Dadar Rookie"
        case 800..<2200:
            return "Bandra Hustler"
        case 2200..<5000:
            return "Lower Parel Pro"
        default:
            return "Churchgate Legend"
        }
    }
}

struct RunScoring: Equatable {
    private(set) var score: Int = 0
    private(set) var combo: Int = 1
    private(set) var bestCombo: Int = 1
    private(set) var distance: Float = 0
    var lunchRushActive: Bool = false

    var multiplier: Int {
        combo * (lunchRushActive ? 2 : 1)
    }

    mutating func reset() {
        score = 0
        combo = 1
        bestCombo = 1
        distance = 0
        lunchRushActive = false
    }

    mutating func addDistance(_ meters: Float) {
        guard meters > 0 else { return }
        distance += meters
        score += max(1, Int((meters * Float(multiplier) * 2.0).rounded()))
    }

    mutating func collectPickup() {
        combo = min(combo + 1, 20)
        bestCombo = max(bestCombo, combo)
        score += 40 * multiplier
    }

    mutating func resetCombo() {
        combo = 1
    }

    mutating func scoreBonus(_ points: Int) {
        score += max(points, 0)
    }
}

enum MumbaiPalette {
    static let sky = UIColor(hex: 0x5EB6F0)
    static let skyHorizon = UIColor(hex: 0xF7D48A)
    static let fog = UIColor(hex: 0xC9E6F8)
    static let asphalt = UIColor(hex: 0x3A3D45)
    static let lanePaint = UIColor(white: 0.96, alpha: 1)
    static let curb = UIColor(hex: 0xE8D7B0)
    static let sidewalk = UIColor(hex: 0xD9C7A4)
    static let palmTrunk = UIColor(hex: 0x8A5A32)
    static let palmLeaf = UIColor(hex: 0x2FA34A)
    static let lamp = UIColor(hex: 0x2A2E36)
    static let lampGlow = UIColor(hex: 0xFFE9A0)
    static let steel = UIColor(hex: 0xD5DCE4)
    static let steelLid = UIColor(hex: 0x9AA3B0)
    static let steelSeam = UIColor(hex: 0x4E5662)
    static let kurta = UIColor(hex: 0xF7F4EC)
    static let pajama = UIColor(hex: 0xF3EFE4)
    static let gandhiCap = UIColor(hex: 0xF8F6F0)
    static let skin = UIColor(hex: 0xC48454)
    static let bikeFrame = UIColor(hex: 0x14161A)
    static let wood = UIColor(hex: 0x8B5A2B)
    static let saffron = UIColor(hex: 0xF59E2D)
    static let taxiBlack = UIColor(hex: 0x121214)
    static let taxiYellow = UIColor(hex: 0xF5C518)
    static let pothole = UIColor(hex: 0x1C1A18)
    static let puddle = UIColor(hex: 0x4AA0D8, alpha: 0.82)
    static let chai = UIColor(hex: 0xD4842A)
    static let chaiGlow = UIColor(hex: 0xFFB82E)
    static let lock = UIColor(hex: 0x5AD0D8)
    static let lunch = UIColor(hex: 0xF25B6A)
    static let cloud = UIColor(white: 0.98, alpha: 1)

    static let storefronts: [UIColor] = [
        UIColor(hex: 0xF6E27A), // butter yellow
        UIColor(hex: 0xD36A4A), // terracotta
        UIColor(hex: 0xF4B6C8), // pastel pink
        UIColor(hex: 0xC9B6E4), // lavender
        UIColor(hex: 0xA9DCC8)  // mint
    ]

    static let awnings: [UIColor] = [
        UIColor(hex: 0xE23B3B),
        UIColor(hex: 0x1F9A78),
        UIColor(hex: 0xF59E2D),
        UIColor(hex: 0x5B4FCF)
    ]

    static let bunting: [UIColor] = [
        UIColor(hex: 0xF59E2D),
        UIColor(hex: 0xE23B4A),
        UIColor(hex: 0x2FCB6A),
        UIColor(hex: 0x3D8BFF),
        UIColor(hex: 0xFFB82E)
    ]
}

struct DabbawalaSpawnWeights {
    var pothole: Int = 22
    var monsoonPuddle: Int = 16
    var kaaliPeeliTaxi: Int = 18
    var streetHandcart: Int = 14
    var cuttingChai: Int = 12
    var steelDabbaLock: Int = 9
    var lunchRush: Int = 9

    var total: Int {
        pothole + monsoonPuddle + kaaliPeeliTaxi + streetHandcart + cuttingChai + steelDabbaLock + lunchRush
    }

    func kind(forRoll roll: Int) -> MumbaiPickupKind {
        var cursor = max(roll, 0)
        let table: [(Int, MumbaiPickupKind)] = [
            (pothole, .pothole),
            (monsoonPuddle, .monsoonPuddle),
            (kaaliPeeliTaxi, .kaaliPeeliTaxi),
            (streetHandcart, .streetHandcart),
            (cuttingChai, .cuttingChai),
            (steelDabbaLock, .steelDabbaLock),
            (lunchRush, .lunchRush)
        ]
        for (weight, kind) in table {
            if cursor < weight {
                return kind
            }
            cursor -= weight
        }
        return .pothole
    }
}

/// Stage 1 flagship: Mumbai lunch-run with stacked tiffins and wobble physics.
final class DabbawalaDashMode: PlayableGameMode {
    static let modeId = "dabbawala-dash"

    let id = DabbawalaDashMode.modeId
    let title = "Dabbawala Dash"
    let subtitle = "Balance the tiffin stack"
    let city = "Mumbai"
    let stageLabel = "Stage 1"
    let isPlayable = true
    let accent = Color(hex: 0xFFB82E)

    let spawnWeights = DabbawalaSpawnWeights()
    let baseSpeed: Float = 13.5
    let boostSpeedMultiplier: Float = 1.62

    func makeSession(
        gameState: GameState,
        input: InputController,
        haptics: HapticsManager
    ) -> GameSession {
        DabbawalaDashSession(
            mode: self,
            gameState: gameState,
            input: input,
            haptics: haptics
        )
    }
}

final class DabbawalaDashSession: GameSession {
    let scene = SCNScene()
    let cameraNode = SCNNode()

    private let mode: DabbawalaDashMode
    private weak var gameState: GameState?
    private let input: InputController
    private let haptics: HapticsManager

    private let bike = DabbawalaBikeNode()
    private let streetBuilder = MumbaiStreetBuilder()
    private var streetSegments: [SCNNode] = []
    private var livePickups: [MumbaiObstacleNode] = []
    private var clouds: [SCNNode] = []

    private var balance = TiffinBalanceSystem()
    private var scoring = RunScoring()
    private var lane = 1
    private var targetX: Float = 0
    private var laneMotion = LaneMotion(x: 0, targetX: 0)
    private var speedSmoother = SpeedSmoother(value: 13.5)
    private var jumpTimer: Float = 0
    private var landingTimer: Float = 0
    private var wasAirborne = false
    private var slowTimer: Float = 0
    private var spawnCooldown: Float = 0.8
    private var elapsed: Float = 0
    private var chaiCharge: Float = 0
    private var chaiTimer: Float = 0
    private var lockTimer: Float = 0
    private var lunchTimer: Float = 0
    private var invulnerableTimer: Float = 0
    private var finished = false
    private var cameraX: Float = 0
    private var cameraY: Float = 5.4
    private var cameraFOV: CGFloat = 58
    private let speedStreaks = MumbaiVFX.makeSpeedStreaks()
    private var rng = SystemRandomNumberGenerator()

    private let jumpDuration: Float = 0.62
    private let landingDuration: Float = 0.18
    private let recycleZ: Float = 18
    private let spawnZ: Float = -96

    init(
        mode: DabbawalaDashMode,
        gameState: GameState,
        input: InputController,
        haptics: HapticsManager
    ) {
        self.mode = mode
        self.gameState = gameState
        self.input = input
        self.haptics = haptics
        configureScene()
    }

    func start() {
        finished = false
        balance.reset()
        scoring.reset()
        lane = 1
        targetX = InputController.laneX(lane)
        laneMotion.reset(x: targetX)
        speedSmoother.reset(mode.baseSpeed)
        jumpTimer = 0
        landingTimer = 0
        wasAirborne = false
        cameraX = 0
        cameraY = 5.4
        cameraFOV = 58
        bike.position = SCNVector3(targetX, 0, 0)
        bike.eulerAngles = SCNVector3Zero
        publishHUD()
        DispatchQueue.main.async { [haptics] in
            haptics.prepare()
        }
    }

    func teardown() {
        livePickups.forEach { $0.removeFromParentNode() }
        livePickups.removeAll()
    }

    func activateBoost() {
        guard chaiCharge >= 1, chaiTimer <= 0, !finished else { return }
        chaiCharge = 0
        chaiTimer = 3.4
        invulnerableTimer = 3.4
        DispatchQueue.main.async { [haptics] in
            haptics.boost()
        }
    }

    func update(deltaTime: TimeInterval) {
        guard !finished else { return }
        let dt = Float(deltaTime)
        elapsed += dt
        handleInput()
        tickTimers(dt: dt)
        advanceWorld(dt: dt)
        updateBike(dt: dt)
        balance.stabilizerActive = lockTimer > 0
        balance.update(deltaTime: dt)
        if balance.droppedThisStep {
            scoring.resetCombo()
            bike.dropTopTiffin()
            DispatchQueue.main.async { [haptics] in
                haptics.tiffinDrop()
            }
            if balance.isWipedOut {
                endRun(reason: "The dabba stack spilled across the lane.")
                return
            }
        }
        collide()
        scoring.lunchRushActive = lunchTimer > 0
        scoring.addDistance(currentSpeed * dt)
        bike.applyWobble(tilt: balance.tilt, tiffinsRemaining: balance.tiffinsRemaining)
        bike.spinWheels(speed: currentSpeed, dt: dt)
        let squash = landingTimer > 0 ? landingTimer / landingDuration : 0
        bike.applyRide(
            speed: currentSpeed,
            dt: dt,
            lateralVelocity: laneMotion.velocity,
            airborne: isAirborne,
            landingSquash: squash
        )
        updateCamera(dt: dt)
        publishHUD()
    }

    private var targetSpeed: Float {
        var speed = mode.baseSpeed + min(elapsed * 0.18, 10)
        if chaiTimer > 0 {
            speed *= mode.boostSpeedMultiplier
        }
        if slowTimer > 0 {
            speed *= 0.72
        }
        return speed
    }

    private var currentSpeed: Float {
        speedSmoother.value
    }

    private var isAirborne: Bool {
        jumpTimer > 0
    }

    private func configureScene() {
        scene.background.contents = MumbaiSignage.skyGradientImage()
        scene.fogColor = MumbaiPalette.fog
        scene.fogStartDistance = 34
        scene.fogEndDistance = 108
        scene.fogDensityExponent = 1.05

        let ambient = SCNNode()
        ambient.light = SCNLight()
        ambient.light?.type = .ambient
        ambient.light?.color = UIColor(red: 0.78, green: 0.82, blue: 0.90, alpha: 1)
        ambient.light?.intensity = 420
        scene.rootNode.addChildNode(ambient)

        let sun = SCNNode()
        sun.light = SCNLight()
        sun.light?.type = .directional
        sun.light?.color = UIColor(red: 1, green: 0.95, blue: 0.82, alpha: 1)
        sun.light?.intensity = 1250
        sun.light?.castsShadow = true
        sun.light?.shadowRadius = 4
        sun.light?.shadowSampleCount = 8
        sun.eulerAngles = SCNVector3(-0.95, 0.42, 0)
        scene.rootNode.addChildNode(sun)

        let fill = SCNNode()
        fill.light = SCNLight()
        fill.light?.type = .directional
        fill.light?.color = UIColor(red: 0.72, green: 0.82, blue: 1.0, alpha: 1)
        fill.light?.intensity = 280
        fill.eulerAngles = SCNVector3(-0.2, -0.8, 0)
        scene.rootNode.addChildNode(fill)

        cameraNode.camera = SCNCamera()
        cameraNode.camera?.zFar = 160
        cameraNode.camera?.fieldOfView = 58
        cameraNode.camera?.wantsHDR = true
        cameraNode.camera?.wantsExposureAdaptation = false
        cameraNode.camera?.bloomIntensity = 0.48
        cameraNode.camera?.bloomThreshold = 0.68
        cameraNode.camera?.bloomBlurRadius = 7
        cameraNode.position = SCNVector3(0, 5.4, 9.2)
        cameraNode.look(at: SCNVector3(0, 1.1, -8))
        cameraNode.addParticleSystem(speedStreaks)
        scene.rootNode.addChildNode(cameraNode)

        bike.position = SCNVector3(0, 0, 0)
        scene.rootNode.addChildNode(bike)

        streetBuilder.populate(into: scene.rootNode, segments: &streetSegments)
        populateClouds()
    }

    private func populateClouds() {
        clouds.removeAll()
        let placements: [(Float, Float, Float, Float)] = [
            (-10, 11.5, -28, 1.1),
            (8, 13.2, -46, 1.35),
            (-4, 12.4, -68, 0.95),
            (12, 14.0, -86, 1.2),
            (-14, 12.8, -18, 0.85)
        ]
        for (index, item) in placements.enumerated() {
            let cloud = MumbaiSignage.makeCloud(scale: item.3)
            cloud.name = "cloud-\(index)"
            cloud.position = SCNVector3(item.0, item.1, item.2)
            scene.rootNode.addChildNode(cloud)
            clouds.append(cloud)
        }
    }

    private func handleInput() {
        for event in input.drain() {
            switch event {
            case .swipeLeft:
                shiftLane(-1)
            case .swipeRight:
                shiftLane(1)
            case .swipeUp:
                beginJump()
            case .swipeDown:
                balance.steady()
                DispatchQueue.main.async { [haptics] in
                    haptics.steady()
                }
            case .tap:
                activateBoost()
            }
        }
    }

    private func shiftLane(_ delta: Int) {
        let next = InputController.applyLaneDelta(lane, delta: delta)
        guard next != lane else { return }
        let direction = next - lane
        lane = next
        targetX = InputController.laneX(lane)
        balance.applyLaneChange(direction: direction)
        DispatchQueue.main.async { [haptics] in
            haptics.laneChange()
        }
    }

    private func beginJump() {
        guard jumpTimer <= 0 else { return }
        jumpTimer = jumpDuration
        DispatchQueue.main.async { [haptics] in
            haptics.jump()
        }
    }

    private func tickTimers(dt: Float) {
        jumpTimer = max(0, jumpTimer - dt)
        landingTimer = max(0, landingTimer - dt)
        speedSmoother.update(toward: targetSpeed, deltaTime: dt)
        slowTimer = max(0, slowTimer - dt)
        chaiTimer = max(0, chaiTimer - dt)
        lockTimer = max(0, lockTimer - dt)
        lunchTimer = max(0, lunchTimer - dt)
        invulnerableTimer = max(0, invulnerableTimer - dt)
        spawnCooldown -= dt
        if spawnCooldown <= 0 {
            spawnPickup()
            spawnCooldown = Float.random(in: 0.55...1.05, using: &rng)
        }
    }

    private func advanceWorld(dt: Float) {
        let dz = currentSpeed * dt
        streetBuilder.scroll(segments: streetSegments, dz: dz, recycleZ: recycleZ)
        for pickup in livePickups {
            pickup.position.z += dz
            pickup.tickSway(time: elapsed)
        }
        livePickups.removeAll { pickup in
            if pickup.position.z > recycleZ {
                pickup.removeFromParentNode()
                return true
            }
            return false
        }
        for cloud in clouds {
            cloud.position.x += dt * 0.55
            cloud.position.z += dz * 0.18
            if cloud.position.x > 18 {
                cloud.position.x = -18
            }
            if cloud.position.z > 12 {
                cloud.position.z = -90
            }
        }
    }

    private func updateBike(dt: Float) {
        laneMotion.targetX = targetX
        laneMotion.update(deltaTime: dt)
        bike.position.x = laneMotion.x

        if jumpTimer > 0 {
            let t = 1 - (jumpTimer / jumpDuration)
            let height = sin(t * Float.pi) * 1.15
            bike.position.y = height
            wasAirborne = true
        } else {
            if wasAirborne {
                wasAirborne = false
                landingTimer = landingDuration
                MumbaiVFX.landingDust(at: bike.position, in: scene.rootNode)
                DispatchQueue.main.async { [haptics] in
                    haptics.landing()
                }
            }
            if landingTimer > 0 {
                let t = 1 - (landingTimer / landingDuration)
                bike.position.y = sin(t * Float.pi) * 0.07
            } else {
                bike.position.y = 0
            }
        }
    }

    private func updateCamera(dt: Float) {
        let follow = min(1, dt * 6.5)
        cameraX += (bike.position.x * 0.46 - cameraX) * follow
        let bob = sin(elapsed * 7.2) * 0.035
        let jumpFollow = bike.position.y * 0.16
        cameraY += ((5.4 + bob + jumpFollow) - cameraY) * min(1, dt * 8)
        cameraNode.position = SCNVector3(cameraX, cameraY, 9.2)

        let speedT = min(1, max(0, (currentSpeed - mode.baseSpeed) / 16))
        let boostT: Float = chaiTimer > 0 ? 1 : 0
        let targetFOV = CGFloat(58 + speedT * 5.5 + boostT * 2.4)
        cameraFOV += (targetFOV - cameraFOV) * CGFloat(min(1, dt * 3.2))
        cameraNode.camera?.fieldOfView = cameraFOV

        let lookX = bike.position.x * 0.22
        cameraNode.look(at: SCNVector3(lookX, 1.15 + bike.position.y * 0.2, -8.4))
        cameraNode.eulerAngles.z = laneMotion.velocity * -0.012

        let streakRate = CGFloat(max(0, currentSpeed - 12) * 3.4 + (chaiTimer > 0 ? 28 : 0))
        speedStreaks.birthRate = streakRate
        speedStreaks.particleVelocity = CGFloat(currentSpeed * 0.9)
    }

    private func spawnPickup() {
        let occupied = Set(livePickups.filter { $0.position.z < spawnZ + 10 }.map(\.lane))
        var laneChoice = Int.random(in: 0..<InputController.laneCount, using: &rng)
        if occupied.contains(laneChoice), occupied.count < InputController.laneCount {
            for candidate in 0..<InputController.laneCount where !occupied.contains(candidate) {
                laneChoice = candidate
                break
            }
        }
        let roll = Int.random(in: 0..<max(mode.spawnWeights.total, 1), using: &rng)
        let kind = mode.spawnWeights.kind(forRoll: roll)
        let node = MumbaiObstacleNode(kind: kind, lane: laneChoice)
        node.position = SCNVector3(InputController.laneX(laneChoice), 0, spawnZ)
        scene.rootNode.addChildNode(node)
        livePickups.append(node)
    }

    private func collide() {
        for pickup in livePickups where !pickup.consumed {
            let overlapping = CollisionMath.overlaps(
                bikeX: bike.position.x,
                bikeZ: bike.position.z,
                pickupX: pickup.position.x,
                pickupZ: pickup.position.z,
                halfWidth: pickup.hitHalfWidth,
                halfDepth: pickup.hitDepth
            )
            let near = CollisionMath.overlaps(
                bikeX: bike.position.x,
                bikeZ: bike.position.z,
                pickupX: pickup.position.x,
                pickupZ: pickup.position.z,
                halfWidth: pickup.hitHalfWidth,
                halfDepth: pickup.hitDepth + 0.85
            )
            if pickup.kind == .monsoonPuddle, near {
                pickup.splashIfNeeded()
            }
            guard overlapping else { continue }
            resolve(pickup)
        }
    }

    private func resolve(_ pickup: MumbaiObstacleNode) {
        switch pickup.kind {
        case .pothole:
            if isAirborne { return }
            pickup.consumed = true
            pickup.opacity = 0.35
            balance.applyPothole()
            MumbaiVFX.impactDust(at: pickup.position, in: scene.rootNode)
        case .monsoonPuddle:
            pickup.splashIfNeeded()
            if isAirborne { return }
            pickup.consumed = true
            pickup.opacity = 0.4
            balance.applyPuddle()
            slowTimer = 0.7
        case .kaaliPeeliTaxi:
            if invulnerableTimer > 0 { return }
            pickup.consumed = true
            MumbaiVFX.crashBurst(at: bike.position, in: scene.rootNode)
            endRun(reason: "A Kaali-Peeli taxi cut across the dabba line.")
        case .streetHandcart:
            if isAirborne || invulnerableTimer > 0 { return }
            pickup.consumed = true
            MumbaiVFX.crashBurst(at: bike.position, in: scene.rootNode)
            endRun(reason: "The lunch run clipped a street handcart.")
        case .cuttingChai:
            pickup.collect()
            chaiCharge = 1
            scoring.collectPickup()
            MumbaiVFX.pickupBurst(at: pickup.position, color: pickup.pickupTint, in: scene.rootNode)
            DispatchQueue.main.async { [haptics] in
                haptics.pickup()
            }
        case .steelDabbaLock:
            pickup.collect()
            lockTimer = 6.0
            scoring.collectPickup()
            MumbaiVFX.pickupBurst(at: pickup.position, color: pickup.pickupTint, in: scene.rootNode)
            DispatchQueue.main.async { [haptics] in
                haptics.pickup()
            }
        case .lunchRush:
            pickup.collect()
            lunchTimer = 7.0
            scoring.collectPickup()
            MumbaiVFX.pickupBurst(at: pickup.position, color: pickup.pickupTint, in: scene.rootNode)
            DispatchQueue.main.async { [haptics] in
                haptics.pickup()
            }
        }
    }

    private func endRun(reason: String) {
        guard !finished else { return }
        finished = true
        DispatchQueue.main.async { [weak self] in
            guard let self else { return }
            self.haptics.crash()
            self.gameState?.applyHUD(
                score: self.scoring.score,
                distanceMeters: Int(self.scoring.distance.rounded()),
                combo: self.scoring.combo,
                bestCombo: self.scoring.bestCombo,
                tiffinsRemaining: self.balance.tiffinsRemaining,
                wobbleNormalized: Double(self.balance.normalizedWobble),
                balanceSigned: Double(self.balance.signedNormalizedTilt),
                chaiBoostCharge: Double(self.chaiCharge),
                chaiBoostActive: self.chaiTimer > 0,
                chaiBoostRemaining: Double(self.chaiTimer),
                dabbaLockRemaining: Double(self.lockTimer),
                lunchRushRemaining: Double(self.lunchTimer)
            )
            self.gameState?.finishRun(reason: reason)
        }
    }

    private func publishHUD() {
        let snapshot = (
            scoring.score,
            Int(scoring.distance.rounded()),
            scoring.combo,
            scoring.bestCombo,
            balance.tiffinsRemaining,
            Double(balance.normalizedWobble),
            Double(balance.signedNormalizedTilt),
            Double(chaiCharge),
            chaiTimer > 0,
            Double(chaiTimer),
            Double(lockTimer),
            Double(lunchTimer)
        )
        DispatchQueue.main.async { [weak self] in
            guard let self, let state = self.gameState, state.phase == .playing else { return }
            state.applyHUD(
                score: snapshot.0,
                distanceMeters: snapshot.1,
                combo: snapshot.2,
                bestCombo: snapshot.3,
                tiffinsRemaining: snapshot.4,
                wobbleNormalized: snapshot.5,
                balanceSigned: snapshot.6,
                chaiBoostCharge: snapshot.7,
                chaiBoostActive: snapshot.8,
                chaiBoostRemaining: snapshot.9,
                dabbaLockRemaining: snapshot.10,
                lunchRushRemaining: snapshot.11
            )
        }
    }
}

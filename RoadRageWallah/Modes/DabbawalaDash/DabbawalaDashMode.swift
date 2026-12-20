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
}

enum MumbaiPalette {
    static let sky = UIColor(red: 0.45, green: 0.78, blue: 0.96, alpha: 1)
    static let fog = UIColor(red: 0.62, green: 0.84, blue: 0.95, alpha: 1)
    static let asphalt = UIColor(red: 0.28, green: 0.30, blue: 0.34, alpha: 1)
    static let lanePaint = UIColor(red: 0.98, green: 0.90, blue: 0.42, alpha: 1)
    static let curb = UIColor(red: 0.93, green: 0.86, blue: 0.72, alpha: 1)
    static let sidewalk = UIColor(red: 0.86, green: 0.78, blue: 0.66, alpha: 1)
    static let palmTrunk = UIColor(red: 0.55, green: 0.36, blue: 0.20, alpha: 1)
    static let palmLeaf = UIColor(red: 0.22, green: 0.68, blue: 0.34, alpha: 1)
    static let lamp = UIColor(red: 0.18, green: 0.20, blue: 0.24, alpha: 1)
    static let lampGlow = UIColor(red: 1.00, green: 0.92, blue: 0.55, alpha: 1)
    static let steel = UIColor(red: 0.78, green: 0.82, blue: 0.86, alpha: 1)
    static let steelLid = UIColor(red: 0.62, green: 0.66, blue: 0.72, alpha: 1)
    static let kurta = UIColor(red: 0.96, green: 0.95, blue: 0.90, alpha: 1)
    static let skin = UIColor(red: 0.76, green: 0.52, blue: 0.34, alpha: 1)
    static let bikeFrame = UIColor(red: 0.12, green: 0.13, blue: 0.16, alpha: 1)
    static let saffron = UIColor(red: 1.00, green: 0.55, blue: 0.16, alpha: 1)
    static let taxiBlack = UIColor(red: 0.08, green: 0.08, blue: 0.09, alpha: 1)
    static let taxiYellow = UIColor(red: 0.98, green: 0.82, blue: 0.12, alpha: 1)
    static let pothole = UIColor(red: 0.12, green: 0.11, blue: 0.10, alpha: 1)
    static let puddle = UIColor(red: 0.28, green: 0.52, blue: 0.78, alpha: 0.78)
    static let chai = UIColor(red: 0.72, green: 0.38, blue: 0.16, alpha: 1)
    static let lock = UIColor(red: 0.35, green: 0.72, blue: 0.78, alpha: 1)
    static let lunch = UIColor(red: 0.92, green: 0.32, blue: 0.42, alpha: 1)

    static let storefronts: [UIColor] = [
        UIColor(red: 0.98, green: 0.72, blue: 0.70, alpha: 1),
        UIColor(red: 0.70, green: 0.88, blue: 0.78, alpha: 1),
        UIColor(red: 0.99, green: 0.86, blue: 0.52, alpha: 1),
        UIColor(red: 0.72, green: 0.80, blue: 0.96, alpha: 1),
        UIColor(red: 0.96, green: 0.74, blue: 0.86, alpha: 1),
        UIColor(red: 0.78, green: 0.90, blue: 0.92, alpha: 1)
    ]

    static let awnings: [UIColor] = [
        UIColor(red: 0.92, green: 0.28, blue: 0.32, alpha: 1),
        UIColor(red: 0.18, green: 0.62, blue: 0.58, alpha: 1),
        UIColor(red: 0.96, green: 0.62, blue: 0.18, alpha: 1),
        UIColor(red: 0.42, green: 0.38, blue: 0.82, alpha: 1)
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
    let subtitle = "Balance the lunch dabbas through Mumbai traffic."
    let city = "Mumbai"
    let stageLabel = "Stage 1"
    let isPlayable = true
    let accent = Color(red: 1.0, green: 0.55, blue: 0.16)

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

    private var balance = TiffinBalanceSystem()
    private var scoring = RunScoring()
    private var lane = 1
    private var targetX: Float = 0
    private var jumpTimer: Float = 0
    private var slowTimer: Float = 0
    private var spawnCooldown: Float = 0.8
    private var elapsed: Float = 0
    private var chaiCharge: Float = 0
    private var chaiTimer: Float = 0
    private var lockTimer: Float = 0
    private var lunchTimer: Float = 0
    private var invulnerableTimer: Float = 0
    private var finished = false
    private var rng = SystemRandomNumberGenerator()

    private let jumpDuration: Float = 0.58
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
        bike.position = SCNVector3(targetX, 0, 0)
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
        publishHUD()
    }

    private var currentSpeed: Float {
        var speed = mode.baseSpeed + min(elapsed * 0.18, 10)
        if chaiTimer > 0 {
            speed *= mode.boostSpeedMultiplier
        }
        if slowTimer > 0 {
            speed *= 0.72
        }
        return speed
    }

    private var isAirborne: Bool {
        jumpTimer > 0
    }

    private func configureScene() {
        scene.background.contents = MumbaiPalette.sky
        scene.fogColor = MumbaiPalette.fog
        scene.fogStartDistance = 28
        scene.fogEndDistance = 92
        scene.fogDensityExponent = 1.1

        let ambient = SCNNode()
        ambient.light = SCNLight()
        ambient.light?.type = .ambient
        ambient.light?.color = UIColor(white: 0.72, alpha: 1)
        scene.rootNode.addChildNode(ambient)

        let sun = SCNNode()
        sun.light = SCNLight()
        sun.light?.type = .directional
        sun.light?.color = UIColor(red: 1, green: 0.96, blue: 0.86, alpha: 1)
        sun.light?.intensity = 1100
        sun.eulerAngles = SCNVector3(-0.9, 0.45, 0)
        scene.rootNode.addChildNode(sun)

        cameraNode.camera = SCNCamera()
        cameraNode.camera?.zFar = 140
        cameraNode.camera?.fieldOfView = 58
        cameraNode.position = SCNVector3(0, 5.4, 9.2)
        cameraNode.look(at: SCNVector3(0, 1.1, -8))
        scene.rootNode.addChildNode(cameraNode)

        bike.position = SCNVector3(0, 0, 0)
        scene.rootNode.addChildNode(bike)

        streetBuilder.populate(into: scene.rootNode, segments: &streetSegments)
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
    }

    private func updateBike(dt: Float) {
        let currentX = bike.position.x
        let blended = currentX + (targetX - currentX) * min(1, dt * 12)
        bike.position.x = blended

        if jumpTimer > 0 {
            let t = 1 - (jumpTimer / jumpDuration)
            let height = sin(t * Float.pi) * 1.15
            bike.position.y = height
        } else {
            bike.position.y = 0
        }

        cameraNode.position.x = bike.position.x * 0.28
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
            let sameLane = pickup.lane == lane && abs(pickup.position.x - bike.position.x) < 1.15
            let close = abs(pickup.position.z - bike.position.z) < pickup.hitDepth
            guard sameLane, close else { continue }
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
        case .monsoonPuddle:
            if isAirborne { return }
            pickup.consumed = true
            pickup.opacity = 0.4
            balance.applyPuddle()
            slowTimer = 0.7
        case .kaaliPeeliTaxi:
            if invulnerableTimer > 0 { return }
            pickup.consumed = true
            endRun(reason: "A Kaali-Peeli taxi cut across the dabba line.")
        case .streetHandcart:
            if isAirborne || invulnerableTimer > 0 { return }
            pickup.consumed = true
            endRun(reason: "The lunch run clipped a street handcart.")
        case .cuttingChai:
            pickup.collect()
            chaiCharge = 1
            scoring.collectPickup()
            DispatchQueue.main.async { [haptics] in
                haptics.pickup()
            }
        case .steelDabbaLock:
            pickup.collect()
            lockTimer = 6.0
            scoring.collectPickup()
            DispatchQueue.main.async { [haptics] in
                haptics.pickup()
            }
        case .lunchRush:
            pickup.collect()
            lunchTimer = 7.0
            scoring.collectPickup()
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
                chaiBoostCharge: snapshot.6,
                chaiBoostActive: snapshot.7,
                chaiBoostRemaining: snapshot.8,
                dabbaLockRemaining: snapshot.9,
                lunchRushRemaining: snapshot.10
            )
        }
    }
}

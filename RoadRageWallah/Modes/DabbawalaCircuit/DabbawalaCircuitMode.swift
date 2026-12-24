import Foundation
import SceneKit
import SwiftUI
import UIKit

/// Open 3D Mumbai neighborhood slice: free steering, junctions, gullies, and lunch deliveries.
final class DabbawalaCircuitMode: PlayableGameMode {
    static let modeId = "dabbawala-circuit"

    let id = DabbawalaCircuitMode.modeId
    let title = "Dabbawala Circuit"
    let subtitle = "Steer the neighborhood lunch run"
    let city = "Mumbai"
    let stageLabel = "Open Ride"
    let isPlayable = true
    let accent = Color(hex: 0x7ED0FF)

    let baseSpeed: Float = 11.2
    let boostSpeedMultiplier: Float = 1.55

    func makeSession(
        gameState: GameState,
        input: InputController,
        haptics: HapticsManager
    ) -> GameSession {
        DabbawalaCircuitSession(
            mode: self,
            gameState: gameState,
            input: input,
            haptics: haptics
        )
    }
}

final class DabbawalaCircuitSession: GameSession {
    let scene = SCNScene()
    let cameraNode = SCNNode()

    private let mode: DabbawalaCircuitMode
    private weak var gameState: GameState?
    private let input: InputController
    private let haptics: HapticsManager

    private let bike = DabbawalaBikeNode()
    private let worldBuilder = NeighborhoodWorldBuilder()
    private var ride = OpenRideMotion(
        x: NeighborhoodMap.spawn.x,
        z: NeighborhoodMap.spawn.z,
        heading: NeighborhoodMap.spawnHeading,
        speed: 11.2
    )
    private var quest = DeliveryQuest()
    private var balance = TiffinBalanceSystem()
    private var scoring = RunScoring()
    private var speedSmoother = SpeedSmoother(value: 11.2)
    private var lightClock = TrafficLightClock()
    private var markerNode = SCNNode()
    private var actors: [NeighborhoodActorNode] = []
    private var chaiNodes: [SCNNode] = []
    private var lockNode: SCNNode?
    private let trafficLight = TrafficLightNode()
    private var rival: NeighborhoodActorNode?

    private var elapsed: Float = 0
    private var chaiCharge: Float = 0
    private var chaiTimer: Float = 0
    private var lockTimer: Float = 0
    private var lunchTimer: Float = 0
    private var hornCooldown: Float = 0
    private var bumpTimer: Float = 0
    private var cameraHeading: Float = 0
    private var cameraFOV: CGFloat = 60
    private var finished = false
    private var sprintArmed = false
    private var sprintWon = false
    private var heldSteer: Float = 0

    init(
        mode: DabbawalaCircuitMode,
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
        quest.reset()
        lightClock.reset()
        ride = OpenRideMotion(
            x: NeighborhoodMap.spawn.x,
            z: NeighborhoodMap.spawn.z,
            heading: NeighborhoodMap.spawnHeading,
            speed: mode.baseSpeed
        )
        speedSmoother.reset(mode.baseSpeed)
        cameraHeading = ride.heading
        hornCooldown = 0
        bumpTimer = 0
        sprintArmed = false
        sprintWon = false
        bike.position = SCNVector3(ride.x, 0, ride.z)
        bike.eulerAngles = SCNVector3(0, ride.heading, 0)
        refreshMarker()
        publishHUD()
        DispatchQueue.main.async { [haptics] in
            haptics.prepare()
        }
    }

    func teardown() {}

    func activateBoost() {
        guard chaiCharge >= 1, chaiTimer <= 0, !finished else { return }
        chaiCharge = 0
        chaiTimer = 3.4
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
        updateRide(dt: dt)
        updateActors(dt: dt)
        updateRival(dt: dt)
        balance.stabilizerActive = lockTimer > 0
        balance.applyTurn(steer: ride.steer, speed: ride.speed, deltaTime: dt)
        balance.update(deltaTime: dt)
        if balance.droppedThisStep {
            scoring.resetCombo()
            bike.dropTopTiffin()
            DispatchQueue.main.async { [haptics] in
                haptics.tiffinDrop()
            }
            if balance.isWipedOut {
                endRun(reason: "The dabba stack spilled across the neighborhood.")
                return
            }
        }
        collectStreetPickups()
        resolveDelivery()
        collideActors()
        scoring.lunchRushActive = lunchTimer > 0
        scoring.addDistance(ride.speed * dt)
        bike.position = SCNVector3(ride.x, 0, ride.z)
        // SceneKit positive yaw turns the -Z-facing bike toward -X, so visual yaw is negated.
        bike.eulerAngles.y = -ride.heading
        bike.applyWobble(tilt: balance.tilt, tiffinsRemaining: balance.tiffinsRemaining)
        bike.spinWheels(speed: ride.speed, dt: dt)
        bike.applyRide(
            speed: ride.speed,
            dt: dt,
            lateralVelocity: ride.steer * ride.speed * 0.55,
            airborne: false,
            landingSquash: 0
        )
        markerNode.eulerAngles.y = elapsed * 1.4
        markerNode.position.y = 0.08 + sin(elapsed * 3.2) * 0.06
        updateCamera(dt: dt)
        publishHUD()
    }

    private var targetSpeed: Float {
        var speed = mode.baseSpeed
        if chaiTimer > 0 {
            speed *= mode.boostSpeedMultiplier
        }
        if bumpTimer > 0 {
            speed *= 0.62
        }
        return speed
    }

    private func configureScene() {
        scene.background.contents = MumbaiSignage.skyGradientImage()
        scene.fogColor = MumbaiPalette.fog
        scene.fogStartDistance = 42
        scene.fogEndDistance = 128
        scene.fogDensityExponent = 1.02

        let ambient = SCNNode()
        ambient.light = SCNLight()
        ambient.light?.type = .ambient
        ambient.light?.color = UIColor(red: 0.78, green: 0.82, blue: 0.90, alpha: 1)
        ambient.light?.intensity = 430
        scene.rootNode.addChildNode(ambient)

        let sun = SCNNode()
        sun.light = SCNLight()
        sun.light?.type = .directional
        sun.light?.color = UIColor(red: 1, green: 0.95, blue: 0.82, alpha: 1)
        sun.light?.intensity = 1220
        sun.light?.castsShadow = true
        sun.eulerAngles = SCNVector3(-0.95, 0.42, 0)
        scene.rootNode.addChildNode(sun)

        cameraNode.camera = SCNCamera()
        cameraNode.camera?.zFar = 180
        cameraNode.camera?.fieldOfView = 60
        cameraNode.camera?.wantsHDR = true
        cameraNode.camera?.bloomIntensity = 0.42
        cameraNode.camera?.bloomThreshold = 0.7
        cameraNode.position = SCNVector3(0, 5.6, 83)
        scene.rootNode.addChildNode(cameraNode)

        bike.position = SCNVector3(NeighborhoodMap.spawn.x, 0, NeighborhoodMap.spawn.z)
        bike.eulerAngles.y = -NeighborhoodMap.spawnHeading
        scene.rootNode.addChildNode(bike)

        worldBuilder.populate(into: scene.rootNode)
        scene.rootNode.addChildNode(markerNode)
        spawnActors()
        spawnPickups()
        trafficLight.position = SCNVector3(44.8, 0, 44.8)
        scene.rootNode.addChildNode(trafficLight)
        refreshMarker()
    }

    private func spawnActors() {
        actors.forEach { $0.removeFromParentNode() }
        actors.removeAll()
        let specs: [(NeighborhoodActorKind, Float, Float)] = [
            (.cow, 1.4, 48),
            (.scooter, 38.2, 22),
            (.scooter, 41.6, 58),
            (.pedestrian, 6.4, 40),
            (.pedestrian, 40, 6.2),
            (.pedestrian, 74.2, 40),
            (.pedestrian, 20, 12)
        ]
        for spec in specs {
            let actor = NeighborhoodActorNode(kind: spec.0, x: spec.1, z: spec.2)
            scene.rootNode.addChildNode(actor)
            actors.append(actor)
        }
        let rivalNode = NeighborhoodActorNode(kind: .rival, x: 41.6, z: 48.5)
        rivalNode.eulerAngles.y = Float.pi
        scene.rootNode.addChildNode(rivalNode)
        rival = rivalNode
        actors.append(rivalNode)
    }

    private func spawnPickups() {
        chaiNodes.forEach { $0.removeFromParentNode() }
        chaiNodes.removeAll()
        let chaiSpots: [(Float, Float)] = [(0, 52), (40, 28), (80, 40), (20, 20)]
        for spot in chaiSpots {
            let chai = NeighborhoodMarkerFactory.makeChai()
            chai.position = SCNVector3(spot.0, 0.55, spot.1)
            scene.rootNode.addChildNode(chai)
            chaiNodes.append(chai)
        }
        lockNode?.removeFromParentNode()
        let lock = NeighborhoodMarkerFactory.makeLock()
        lock.position = SCNVector3(40, 0.55, 68)
        scene.rootNode.addChildNode(lock)
        lockNode = lock
    }

    private func handleInput() {
        heldSteer = input.currentSteerAxis()
        for event in input.drain() {
            switch event {
            case .swipeLeft:
                heldSteer = min(heldSteer, -0.85)
                input.setSteerAxis(heldSteer)
            case .swipeRight:
                heldSteer = max(heldSteer, 0.85)
                input.setSteerAxis(heldSteer)
            case .swipeDown:
                balance.steady()
                DispatchQueue.main.async { [haptics] in
                    haptics.steady()
                }
            case .swipeUp, .tap:
                honk()
            }
        }
    }

    private func honk() {
        guard hornCooldown <= 0 else { return }
        hornCooldown = 0.85
        DispatchQueue.main.async { [haptics] in
            haptics.horn()
        }
        var nudged = false
        for actor in actors where actor.kind != .rival {
            if HornMath.canNudge(
                bikeX: ride.x,
                bikeZ: ride.z,
                heading: ride.heading,
                actorX: actor.position.x,
                actorZ: actor.position.z
            ) {
                actor.nudge(awayFromX: ride.x, awayFromZ: ride.z)
                nudged = true
            }
        }
        if nudged {
            scoring.collectPickup()
        }
    }

    private func tickTimers(dt: Float) {
        speedSmoother.update(toward: targetSpeed, deltaTime: dt)
        ride.speed = speedSmoother.value
        chaiTimer = max(0, chaiTimer - dt)
        lockTimer = max(0, lockTimer - dt)
        lunchTimer = max(0, lunchTimer - dt)
        hornCooldown = max(0, hornCooldown - dt)
        bumpTimer = max(0, bumpTimer - dt)
        lightClock.update(deltaTime: dt)
        trafficLight.apply(phase: lightClock.phase)
        for chai in chaiNodes {
            chai.position.y = 0.55 + sin(elapsed * 4 + chai.position.x) * 0.08
            chai.eulerAngles.y = elapsed * 1.6
        }
        lockNode?.position.y = 0.55 + sin(elapsed * 3.4) * 0.07
        lockNode?.eulerAngles.y = elapsed * 1.3
    }

    private func updateRide(dt: Float) {
        let previousX = ride.x
        let previousZ = ride.z
        ride.update(steerAxis: heldSteer, deltaTime: dt)
        if ride.x == previousX, ride.z == previousZ, ride.speed > 2, bumpTimer <= 0 {
            balance.applyPuddle()
            bumpTimer = 0.45
        }
    }

    private func updateActors(dt: Float) {
        for actor in actors where actor.kind != .rival {
            actor.tick(time: elapsed, dt: dt)
        }
    }

    private func updateRival(dt: Float) {
        guard let rival else { return }
        let nearLight = NeighborhoodMap.distance(fromX: ride.x, fromZ: ride.z, toX: 40, toZ: 40) < 16
        if lightClock.phase == .red, nearLight {
            sprintArmed = true
            rival.position = SCNVector3(41.6, 0, 48.5)
            rival.eulerAngles.y = Float.pi
            rival.racing = false
        }
        if sprintArmed, lightClock.phase == .green, !sprintWon {
            rival.racing = true
            rival.position.z -= 9.4 * dt
            rival.eulerAngles.y = Float.pi
            if ride.z < 8, abs(ride.x - 40) < 6, rival.position.z > ride.z {
                sprintWon = true
                sprintArmed = false
                scoring.scoreBonus(220)
                lunchTimer = max(lunchTimer, 4)
            }
            if rival.position.z < 6 {
                sprintArmed = false
                rival.racing = false
            }
        }
        rival.tick(time: elapsed, dt: dt)
    }

    private func collectStreetPickups() {
        for chai in chaiNodes where !chai.isHidden {
            if NeighborhoodMap.distance(fromX: ride.x, fromZ: ride.z, toX: chai.position.x, toZ: chai.position.z) < 1.8 {
                chai.isHidden = true
                chaiCharge = 1
                scoring.collectPickup()
                MumbaiVFX.pickupBurst(at: chai.position, color: MumbaiPalette.chaiGlow, in: scene.rootNode)
                DispatchQueue.main.async { [haptics] in
                    haptics.pickup()
                }
            }
        }
        if let lockNode, !lockNode.isHidden,
           NeighborhoodMap.distance(fromX: ride.x, fromZ: ride.z, toX: lockNode.position.x, toZ: lockNode.position.z) < 1.8 {
            lockNode.isHidden = true
            lockTimer = 6
            scoring.collectPickup()
            MumbaiVFX.pickupBurst(at: lockNode.position, color: MumbaiPalette.lock, in: scene.rootNode)
            DispatchQueue.main.async { [haptics] in
                haptics.pickup()
            }
        }
    }

    private func resolveDelivery() {
        let event = quest.tryInteract(x: ride.x, z: ride.z)
        switch event {
        case .pickedUp:
            scoring.collectPickup()
            lunchTimer = 5
            refreshMarker()
            MumbaiVFX.pickupBurst(at: bike.position, color: MumbaiPalette.saffron, in: scene.rootNode)
            DispatchQueue.main.async { [haptics] in
                haptics.pickup()
            }
        case .delivered:
            scoring.scoreBonus(180)
            scoring.collectPickup()
            refreshMarker()
            MumbaiVFX.pickupBurst(at: bike.position, color: UIColor(hex: 0x2FCB6A), in: scene.rootNode)
            DispatchQueue.main.async { [haptics] in
                haptics.pickup()
            }
        case .finished:
            scoring.scoreBonus(400)
            endRun(reason: "Lunch reached every office on the neighborhood circuit.", success: true)
        case .none:
            break
        }
    }

    private func collideActors() {
        for actor in actors where actor.isBlocking {
            let distance = NeighborhoodMap.distance(
                fromX: ride.x,
                fromZ: ride.z,
                toX: actor.position.x,
                toZ: actor.position.z
            )
            guard distance < 1.35 else { continue }
            balance.applyPothole()
            bumpTimer = 0.55
            actor.nudge(awayFromX: ride.x, awayFromZ: ride.z)
            MumbaiVFX.impactDust(at: bike.position, in: scene.rootNode)
        }
    }

    private func refreshMarker() {
        markerNode.childNodes.forEach { $0.removeFromParentNode() }
        guard let stop = quest.currentStop else {
            markerNode.isHidden = true
            return
        }
        markerNode.isHidden = false
        let marker = NeighborhoodMarkerFactory.makeStopMarker(kind: stop.kind)
        markerNode.addChildNode(marker)
        markerNode.position = SCNVector3(stop.x, 0.08, stop.z)
    }

    private func updateCamera(dt: Float) {
        let follow = min(1, dt * 5.4)
        cameraHeading += NeighborhoodMap.wrapAngle(ride.heading - cameraHeading) * follow
        var back: Float = 8.4
        var camX = ride.x - sin(cameraHeading) * back
        var camZ = ride.z + cos(cameraHeading) * back
        while back > 3.2, !NeighborhoodMap.isOnRoad(x: camX, z: camZ) {
            back -= 0.6
            camX = ride.x - sin(cameraHeading) * back
            camZ = ride.z + cos(cameraHeading) * back
        }
        cameraNode.position = SCNVector3(camX, 5.8, camZ)
        let lookX = ride.x + sin(ride.heading) * 7.5
        let lookZ = ride.z - cos(ride.heading) * 7.5
        cameraNode.look(at: SCNVector3(lookX, 1.25, lookZ))

        let boostT: Float = chaiTimer > 0 ? 1 : 0
        let targetFOV = CGFloat(60 + boostT * 3)
        cameraFOV += (targetFOV - cameraFOV) * CGFloat(min(1, dt * 3))
        cameraNode.camera?.fieldOfView = cameraFOV
    }

    private func endRun(reason: String, success: Bool = false) {
        guard !finished else { return }
        finished = true
        DispatchQueue.main.async { [weak self] in
            guard let self else { return }
            if success {
                self.haptics.pickup()
            } else {
                self.haptics.crash()
            }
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
        let stop = quest.currentStop
        let destinationMeters: Int
        let bearing: Double
        if let stop {
            destinationMeters = Int(NeighborhoodMap.distance(fromX: ride.x, fromZ: ride.z, toX: stop.x, toZ: stop.z).rounded())
            let target = NeighborhoodMap.headingToward(fromX: ride.x, fromZ: ride.z, toX: stop.x, toZ: stop.z)
            bearing = Double(NeighborhoodMap.wrapAngle(target - ride.heading))
        } else {
            destinationMeters = 0
            bearing = 0
        }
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
            Double(lunchTimer),
            quest.objectiveTitle,
            destinationMeters,
            bearing,
            quest.completedCount,
            quest.jobs.count,
            hornCooldown <= 0,
            lightClock.phase == .red && NeighborhoodMap.distance(fromX: ride.x, fromZ: ride.z, toX: 40, toZ: 40) < 18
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
            state.applyNeighborhoodHUD(
                objectiveTitle: snapshot.12,
                destinationMeters: snapshot.13,
                destinationBearing: snapshot.14,
                deliveriesCompleted: snapshot.15,
                deliveriesTotal: snapshot.16,
                hornReady: snapshot.17,
                trafficLightRed: snapshot.18
            )
        }
    }
}

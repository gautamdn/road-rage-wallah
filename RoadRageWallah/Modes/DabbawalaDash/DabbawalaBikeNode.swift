import SceneKit
import UIKit

/// Procedural low-poly dabbawala bicycle: white kurta rider, spinning wheels, wooden rack,
/// and a 4-tier steel tiffin tower whose dabbas tilt with the wobble simulation.
final class DabbawalaBikeNode: SCNNode {
    private let leanNode = SCNNode()
    private let riderRoot = SCNNode()
    private let frontSteer = SCNNode()
    private let frontWheel = SCNNode()
    private let rearWheel = SCNNode()
    private let crank = SCNNode()
    private let pedalL = SCNNode()
    private let pedalR = SCNNode()
    private let thighL = SCNNode()
    private let thighR = SCNNode()
    private let shinL = SCNNode()
    private let shinR = SCNNode()
    private let tiffinStack = SCNNode()
    private var tiffinTiers: [SCNNode] = []
    private var wheelAngle: Float = 0
    private var pedalAngle: Float = 0
    private var lean: Float = 0
    private var steer: Float = 0

    override init() {
        super.init()
        name = "dabbawala-bike"
        addChildNode(leanNode)
        leanNode.addChildNode(riderRoot)
        buildBicycle()
        buildRider()
        buildTiffins()
    }

    required init?(coder: NSCoder) {
        super.init(coder: coder)
    }

    func spinWheels(speed: Float, dt: Float) {
        wheelAngle += speed * dt * 1.8
        frontWheel.eulerAngles.x = wheelAngle
        rearWheel.eulerAngles.x = wheelAngle
    }

    func applyRide(
        speed: Float,
        dt: Float,
        lateralVelocity: Float,
        airborne: Bool,
        landingSquash: Float
    ) {
        let targetLean = max(-0.28, min(0.28, -lateralVelocity * 0.055))
        lean += (targetLean - lean) * min(1, dt * 10)
        leanNode.eulerAngles.z = lean

        let targetSteer = max(-0.42, min(0.42, lateralVelocity * 0.07))
        steer += (targetSteer - steer) * min(1, dt * 12)
        frontSteer.eulerAngles.y = steer
        leanNode.eulerAngles.y = steer * 0.35

        let cadence: Float = airborne ? 0.35 : 1.0
        pedalAngle += speed * dt * 1.55 * cadence
        crank.eulerAngles.x = pedalAngle
        poseLeg(thigh: thighL, shin: shinL, phase: pedalAngle, side: -1, airborne: airborne)
        poseLeg(thigh: thighR, shin: shinR, phase: pedalAngle + Float.pi, side: 1, airborne: airborne)

        let bob = airborne ? 0.04 : sin(pedalAngle * 2) * 0.018
        riderRoot.position.y = bob
        riderRoot.eulerAngles.x = airborne ? -0.08 : sin(pedalAngle * 2) * 0.03

        let squash = max(0, min(1, landingSquash))
        leanNode.scale = SCNVector3(1 + squash * 0.08, 1 - squash * 0.16, 1 + squash * 0.08)
    }

    func applyWobble(tilt: Float, tiffinsRemaining: Int) {
        tiffinStack.eulerAngles.z = tilt * 0.35
        for (index, tier) in tiffinTiers.enumerated() {
            let visible = index < tiffinsRemaining
            tier.isHidden = !visible
            let heightFactor = Float(index + 1) / Float(max(tiffinTiers.count, 1))
            tier.eulerAngles.z = tilt * (0.45 + heightFactor * 0.9)
            tier.position.x = tilt * heightFactor * 0.18
        }
    }

    func dropTopTiffin() {
        guard let top = tiffinTiers.last(where: { !$0.isHidden }) else { return }
        let falling = top.clone()
        falling.isHidden = false
        addChildNode(falling)
        falling.position = convertPosition(top.position, from: top.parent)
        let drop = SCNAction.group([
            SCNAction.moveBy(x: CGFloat(tiltHint()), y: -1.4, z: 1.2, duration: 0.45),
            SCNAction.rotateBy(x: 0.8, y: 0.4, z: 1.1, duration: 0.45),
            SCNAction.fadeOut(duration: 0.45)
        ])
        falling.runAction(SCNAction.sequence([drop, SCNAction.removeFromParentNode()]))
        top.isHidden = true
    }

    private func poseLeg(thigh: SCNNode, shin: SCNNode, phase: Float, side: Float, airborne: Bool) {
        let swing = sin(phase)
        if airborne {
            thigh.eulerAngles.x = 0.95
            shin.eulerAngles.x = -0.85
        } else {
            thigh.eulerAngles.x = 0.42 + swing * 0.38
            shin.eulerAngles.x = -0.55 - swing * 0.42
        }
        thigh.eulerAngles.z = side * 0.04
    }

    private func tiltHint() -> Float {
        tiffinStack.eulerAngles.z >= 0 ? 0.8 : -0.8
    }

    private func buildBicycle() {
        rearWheel.addChildNode(makeWheel())
        rearWheel.position = SCNVector3(0, 0.38, 0.62)
        leanNode.addChildNode(rearWheel)

        frontWheel.addChildNode(makeWheel())
        frontSteer.position = SCNVector3(0, 0.38, -0.62)
        frontSteer.addChildNode(frontWheel)
        leanNode.addChildNode(frontSteer)

        addTube(from: SCNVector3(0, 0.42, 0.58), to: SCNVector3(0, 0.92, 0.22), radius: 0.035)
        addTube(from: SCNVector3(0, 0.92, 0.22), to: SCNVector3(0, 0.58, -0.18), radius: 0.035)
        addTube(from: SCNVector3(0, 0.58, -0.18), to: SCNVector3(0, 0.42, -0.58), radius: 0.032)
        addTube(from: SCNVector3(0, 0.42, 0.58), to: SCNVector3(0, 0.50, -0.08), radius: 0.03)
        addTube(from: SCNVector3(0, 0.92, 0.22), to: SCNVector3(0, 1.02, -0.42), radius: 0.028)

        let chainRing = SCNNode(geometry: SCNTorus(ringRadius: 0.09, pipeRadius: 0.012))
        chainRing.geometry?.firstMaterial = metal(MumbaiPalette.steelLid)
        chainRing.eulerAngles.y = Float.pi / 2
        crank.position = SCNVector3(0, 0.50, -0.08)
        crank.addChildNode(chainRing)

        makePedal(pedalL, x: -0.11)
        makePedal(pedalR, x: 0.11)
        pedalL.position = SCNVector3(-0.11, -0.16, 0)
        pedalR.position = SCNVector3(0.11, 0.16, 0)
        crank.addChildNode(pedalL)
        crank.addChildNode(pedalR)
        leanNode.addChildNode(crank)

        let seatPost = SCNNode(geometry: SCNCylinder(radius: 0.025, height: 0.22))
        seatPost.geometry?.firstMaterial = metal(MumbaiPalette.steelLid)
        seatPost.position = SCNVector3(0, 0.98, 0.24)
        leanNode.addChildNode(seatPost)

        let seat = SCNNode(geometry: SCNBox(width: 0.18, height: 0.06, length: 0.30, chamferRadius: 0.02))
        seat.geometry?.firstMaterial = matte(UIColor(hex: 0x2A241C))
        seat.position = SCNVector3(0, 1.10, 0.26)
        leanNode.addChildNode(seat)

        let stem = SCNNode(geometry: SCNCylinder(radius: 0.022, height: 0.18))
        stem.geometry?.firstMaterial = metal(MumbaiPalette.steel)
        stem.position = SCNVector3(0, 1.08, -0.46)
        leanNode.addChildNode(stem)

        let bars = SCNNode(geometry: SCNCylinder(radius: 0.022, height: 0.56))
        bars.geometry?.firstMaterial = metal(MumbaiPalette.steel)
        bars.eulerAngles.z = Float.pi / 2
        bars.position = SCNVector3(0, 1.16, -0.50)
        leanNode.addChildNode(bars)

        let gripL = SCNNode(geometry: SCNCylinder(radius: 0.03, height: 0.1))
        gripL.geometry?.firstMaterial = matte(UIColor(hex: 0x2A241C))
        gripL.eulerAngles.z = Float.pi / 2
        gripL.position = SCNVector3(-0.28, 1.16, -0.50)
        leanNode.addChildNode(gripL)
        let gripR = gripL.clone()
        gripR.position.x = 0.28
        leanNode.addChildNode(gripR)

        buildWoodenRack()
    }

    private func makePedal(_ node: SCNNode, x: Float) {
        let crankArm = SCNNode(geometry: SCNBox(width: 0.025, height: 0.18, length: 0.025, chamferRadius: 0.004))
        crankArm.geometry?.firstMaterial = metal(MumbaiPalette.steel)
        crankArm.position = SCNVector3(0, x > 0 ? -0.08 : 0.08, 0)
        node.addChildNode(crankArm)
        let plate = SCNNode(geometry: SCNBox(width: 0.08, height: 0.025, length: 0.12, chamferRadius: 0.006))
        plate.geometry?.firstMaterial = matte(UIColor(hex: 0x2A241C))
        node.addChildNode(plate)
    }

    private func buildWoodenRack() {
        let rack = SCNNode()
        rack.position = SCNVector3(0, 0.80, 0.54)
        for i in 0..<5 {
            let slat = SCNNode(geometry: SCNBox(width: 0.44, height: 0.025, length: 0.07, chamferRadius: 0.004))
            slat.geometry?.firstMaterial = matte(MumbaiPalette.wood)
            slat.position = SCNVector3(0, 0, -0.16 + Float(i) * 0.08)
            rack.addChildNode(slat)
        }
        let railL = SCNNode(geometry: SCNBox(width: 0.03, height: 0.05, length: 0.42, chamferRadius: 0.004))
        railL.geometry?.firstMaterial = matte(MumbaiPalette.wood)
        railL.position = SCNVector3(-0.20, 0.02, 0)
        rack.addChildNode(railL)
        let railR = railL.clone()
        railR.position.x = 0.20
        rack.addChildNode(railR)
        leanNode.addChildNode(rack)
    }

    private func buildRider() {
        let hips = SCNNode(geometry: SCNBox(width: 0.28, height: 0.16, length: 0.20, chamferRadius: 0.04))
        hips.geometry?.firstMaterial = matte(MumbaiPalette.pajama)
        hips.position = SCNVector3(0, 1.18, 0.16)
        riderRoot.addChildNode(hips)

        let torso = SCNNode(geometry: SCNBox(width: 0.34, height: 0.46, length: 0.22, chamferRadius: 0.05))
        torso.geometry?.firstMaterial = matte(MumbaiPalette.kurta)
        torso.position = SCNVector3(0, 1.42, 0.10)
        riderRoot.addChildNode(torso)

        let collar = SCNNode(geometry: SCNBox(width: 0.16, height: 0.06, length: 0.12, chamferRadius: 0.02))
        collar.geometry?.firstMaterial = matte(MumbaiPalette.kurta)
        collar.position = SCNVector3(0, 1.64, 0.08)
        riderRoot.addChildNode(collar)

        let head = SCNNode(geometry: SCNSphere(radius: 0.13))
        head.geometry?.firstMaterial = matte(MumbaiPalette.skin)
        head.position = SCNVector3(0, 1.74, 0.06)
        riderRoot.addChildNode(head)

        let cap = SCNNode(geometry: SCNCylinder(radius: 0.145, height: 0.055))
        cap.geometry?.firstMaterial = matte(MumbaiPalette.gandhiCap)
        cap.position = SCNVector3(0, 1.86, 0.06)
        riderRoot.addChildNode(cap)
        let capTop = SCNNode(geometry: SCNSphere(radius: 0.12))
        capTop.geometry?.firstMaterial = matte(MumbaiPalette.gandhiCap)
        capTop.scale = SCNVector3(1, 0.45, 1)
        capTop.position = SCNVector3(0, 1.88, 0.06)
        riderRoot.addChildNode(capTop)

        let armL = SCNNode(geometry: SCNCapsule(capRadius: 0.04, height: 0.42))
        armL.geometry?.firstMaterial = matte(MumbaiPalette.kurta)
        armL.position = SCNVector3(-0.20, 1.36, -0.16)
        armL.eulerAngles.x = 0.85
        riderRoot.addChildNode(armL)

        let armR = armL.clone()
        armR.position.x = 0.20
        riderRoot.addChildNode(armR)

        configureLimb(thighL, radius: 0.048, height: 0.28, color: MumbaiPalette.pajama)
        configureLimb(thighR, radius: 0.048, height: 0.28, color: MumbaiPalette.pajama)
        configureLimb(shinL, radius: 0.04, height: 0.26, color: MumbaiPalette.pajama)
        configureLimb(shinR, radius: 0.04, height: 0.26, color: MumbaiPalette.pajama)
        thighL.position = SCNVector3(-0.10, 1.08, 0.12)
        thighR.position = SCNVector3(0.10, 1.08, 0.12)
        shinL.position = SCNVector3(0, -0.24, 0.02)
        shinR.position = SCNVector3(0, -0.24, 0.02)
        thighL.addChildNode(shinL)
        thighR.addChildNode(shinR)
        riderRoot.addChildNode(thighL)
        riderRoot.addChildNode(thighR)
    }

    private func configureLimb(_ node: SCNNode, radius: CGFloat, height: CGFloat, color: UIColor) {
        node.geometry = SCNCapsule(capRadius: radius, height: height)
        node.geometry?.firstMaterial = matte(color)
    }

    private func buildTiffins() {
        tiffinStack.position = SCNVector3(0, 0.84, 0.54)
        leanNode.addChildNode(tiffinStack)

        for index in 0..<4 {
            let tier = SCNNode()
            let body = SCNNode(geometry: SCNCylinder(radius: 0.165, height: 0.14))
            body.geometry?.firstMaterial = metal(MumbaiPalette.steel, roughness: 0.22)
            let lid = SCNNode(geometry: SCNCylinder(radius: 0.175, height: 0.032))
            lid.geometry?.firstMaterial = metal(MumbaiPalette.steelLid, roughness: 0.28)
            lid.position = SCNVector3(0, 0.08, 0)
            let seam = SCNNode(geometry: SCNTorus(ringRadius: 0.168, pipeRadius: 0.012))
            seam.geometry?.firstMaterial = metal(MumbaiPalette.steelSeam, roughness: 0.4)
            seam.position = SCNVector3(0, 0.01, 0)
            let clasp = SCNNode(geometry: SCNBox(width: 0.04, height: 0.08, length: 0.03, chamferRadius: 0.006))
            clasp.geometry?.firstMaterial = metal(MumbaiPalette.steelLid)
            clasp.position = SCNVector3(0.17, 0.02, 0)
            let claspBack = clasp.clone()
            claspBack.position.x = -0.17
            tier.addChildNode(body)
            tier.addChildNode(lid)
            tier.addChildNode(seam)
            tier.addChildNode(clasp)
            tier.addChildNode(claspBack)
            if index == 3 {
                let handle = SCNNode(geometry: SCNTorus(ringRadius: 0.055, pipeRadius: 0.012))
                handle.geometry?.firstMaterial = metal(MumbaiPalette.steel)
                handle.position = SCNVector3(0, 0.13, 0)
                handle.eulerAngles.x = Float.pi / 2
                tier.addChildNode(handle)
            }
            tier.position = SCNVector3(0, Float(index) * 0.17, 0)
            tiffinStack.addChildNode(tier)
            tiffinTiers.append(tier)
        }
    }

    private func makeWheel() -> SCNNode {
        let root = SCNNode()
        let tire = SCNNode(geometry: SCNTorus(ringRadius: 0.34, pipeRadius: 0.045))
        tire.geometry?.firstMaterial = matte(UIColor(white: 0.07, alpha: 1))
        tire.eulerAngles.z = Float.pi / 2
        root.addChildNode(tire)

        let rim = SCNNode(geometry: SCNTorus(ringRadius: 0.30, pipeRadius: 0.012))
        rim.geometry?.firstMaterial = metal(MumbaiPalette.steel)
        rim.eulerAngles.z = Float.pi / 2
        root.addChildNode(rim)

        let hub = SCNNode(geometry: SCNCylinder(radius: 0.05, height: 0.08))
        hub.geometry?.firstMaterial = metal(MumbaiPalette.steel)
        hub.eulerAngles.z = Float.pi / 2
        root.addChildNode(hub)

        for spokeIndex in 0..<8 {
            let spoke = SCNNode(geometry: SCNBox(width: 0.012, height: 0.58, length: 0.012, chamferRadius: 0))
            spoke.geometry?.firstMaterial = metal(MumbaiPalette.steelLid)
            spoke.eulerAngles.z = Float(spokeIndex) * (.pi / 8)
            root.addChildNode(spoke)
        }
        return root
    }

    private func addTube(from: SCNVector3, to: SCNVector3, radius: CGFloat) {
        let dx = to.x - from.x
        let dy = to.y - from.y
        let dz = to.z - from.z
        let length = CGFloat(sqrt(dx * dx + dy * dy + dz * dz))
        let tube = SCNNode(geometry: SCNCylinder(radius: radius, height: length))
        tube.geometry?.firstMaterial = matte(MumbaiPalette.bikeFrame)
        tube.position = SCNVector3((from.x + to.x) / 2, (from.y + to.y) / 2, (from.z + to.z) / 2)
        tube.look(at: to, up: SCNVector3(0, 1, 0), localFront: SCNVector3(0, 1, 0))
        leanNode.addChildNode(tube)
    }

    private func matte(_ color: UIColor) -> SCNMaterial {
        let material = SCNMaterial()
        material.diffuse.contents = color
        material.locksAmbientWithDiffuse = true
        material.lightingModel = .blinn
        return material
    }

    private func metal(_ color: UIColor, roughness: CGFloat = 0.3) -> SCNMaterial {
        let material = SCNMaterial()
        material.diffuse.contents = color
        material.metalness.contents = 0.88
        material.roughness.contents = roughness
        material.lightingModel = .physicallyBased
        return material
    }
}

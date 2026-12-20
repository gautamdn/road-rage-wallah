import SceneKit
import UIKit

/// Procedural low-poly dabbawala bicycle: rider, spinning wheels, and a stacked tiffin tower
/// whose upper dabbas tilt with the wobble simulation.
final class DabbawalaBikeNode: SCNNode {
    private let frontWheel = SCNNode()
    private let rearWheel = SCNNode()
    private let tiffinStack = SCNNode()
    private var tiffinTiers: [SCNNode] = []
    private var wheelAngle: Float = 0

    override init() {
        super.init()
        name = "dabbawala-bike"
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

    private func tiltHint() -> Float {
        tiffinStack.eulerAngles.z >= 0 ? 0.8 : -0.8
    }

    private func buildBicycle() {
        rearWheel.addChildNode(makeWheel())
        rearWheel.position = SCNVector3(0, 0.38, 0.62)
        addChildNode(rearWheel)

        frontWheel.addChildNode(makeWheel())
        frontWheel.position = SCNVector3(0, 0.38, -0.62)
        addChildNode(frontWheel)

        let frame = SCNNode(geometry: SCNBox(width: 0.08, height: 0.08, length: 1.15, chamferRadius: 0.01))
        frame.geometry?.firstMaterial = Self.material(MumbaiPalette.bikeFrame)
        frame.position = SCNVector3(0, 0.58, 0)
        addChildNode(frame)

        let downTube = SCNNode(geometry: SCNBox(width: 0.07, height: 0.55, length: 0.07, chamferRadius: 0.01))
        downTube.geometry?.firstMaterial = Self.material(MumbaiPalette.saffron)
        downTube.position = SCNVector3(0, 0.62, 0.18)
        downTube.eulerAngles.x = 0.35
        addChildNode(downTube)

        let seat = SCNNode(geometry: SCNBox(width: 0.18, height: 0.06, length: 0.28, chamferRadius: 0.02))
        seat.geometry?.firstMaterial = Self.material(UIColor(red: 0.18, green: 0.16, blue: 0.14, alpha: 1))
        seat.position = SCNVector3(0, 0.92, 0.28)
        addChildNode(seat)

        let bars = SCNNode(geometry: SCNBox(width: 0.52, height: 0.05, length: 0.05, chamferRadius: 0.01))
        bars.geometry?.firstMaterial = Self.material(MumbaiPalette.steel)
        bars.position = SCNVector3(0, 0.98, -0.48)
        addChildNode(bars)

        let rack = SCNNode(geometry: SCNBox(width: 0.42, height: 0.04, length: 0.46, chamferRadius: 0.01))
        rack.geometry?.firstMaterial = Self.material(MumbaiPalette.steelLid)
        rack.position = SCNVector3(0, 0.78, 0.52)
        addChildNode(rack)
    }

    private func buildRider() {
        let torso = SCNNode(geometry: SCNBox(width: 0.34, height: 0.48, length: 0.22, chamferRadius: 0.04))
        torso.geometry?.firstMaterial = Self.material(MumbaiPalette.kurta)
        torso.position = SCNVector3(0, 1.22, 0.12)
        addChildNode(torso)

        let head = SCNNode(geometry: SCNSphere(radius: 0.13))
        head.geometry?.firstMaterial = Self.material(MumbaiPalette.skin)
        head.position = SCNVector3(0, 1.56, 0.08)
        addChildNode(head)

        let cap = SCNNode(geometry: SCNCylinder(radius: 0.14, height: 0.07))
        cap.geometry?.firstMaterial = Self.material(MumbaiPalette.saffron)
        cap.position = SCNVector3(0, 1.68, 0.08)
        addChildNode(cap)

        let armL = SCNNode(geometry: SCNBox(width: 0.08, height: 0.08, length: 0.42, chamferRadius: 0.02))
        armL.geometry?.firstMaterial = Self.material(MumbaiPalette.kurta)
        armL.position = SCNVector3(-0.18, 1.18, -0.16)
        armL.eulerAngles.x = 0.7
        addChildNode(armL)

        let armR = armL.clone()
        armR.position.x = 0.18
        addChildNode(armR)
    }

    private func buildTiffins() {
        tiffinStack.position = SCNVector3(0, 0.82, 0.52)
        addChildNode(tiffinStack)

        for index in 0..<5 {
            let tier = SCNNode()
            let body = SCNNode(geometry: SCNCylinder(radius: 0.16, height: 0.13))
            body.geometry?.firstMaterial = Self.material(MumbaiPalette.steel)
            let lid = SCNNode(geometry: SCNCylinder(radius: 0.17, height: 0.035))
            lid.geometry?.firstMaterial = Self.material(MumbaiPalette.steelLid)
            lid.position = SCNVector3(0, 0.08, 0)
            let band = SCNNode(geometry: SCNTorus(ringRadius: 0.165, pipeRadius: 0.012))
            band.geometry?.firstMaterial = Self.material(MumbaiPalette.saffron)
            band.position = SCNVector3(0, 0.02, 0)
            tier.addChildNode(body)
            tier.addChildNode(lid)
            tier.addChildNode(band)
            tier.position = SCNVector3(0, Float(index) * 0.16, 0)
            tiffinStack.addChildNode(tier)
            tiffinTiers.append(tier)
        }
    }

    private func makeWheel() -> SCNNode {
        let root = SCNNode()
        let tire = SCNNode(geometry: SCNTorus(ringRadius: 0.34, pipeRadius: 0.045))
        tire.geometry?.firstMaterial = Self.material(UIColor(white: 0.08, alpha: 1))
        tire.eulerAngles.z = Float.pi / 2
        root.addChildNode(tire)

        let hub = SCNNode(geometry: SCNCylinder(radius: 0.05, height: 0.08))
        hub.geometry?.firstMaterial = Self.material(MumbaiPalette.steel)
        hub.eulerAngles.z = Float.pi / 2
        root.addChildNode(hub)

        for spokeIndex in 0..<6 {
            let spoke = SCNNode(geometry: SCNBox(width: 0.015, height: 0.62, length: 0.015, chamferRadius: 0))
            spoke.geometry?.firstMaterial = Self.material(MumbaiPalette.steelLid)
            spoke.eulerAngles.z = Float(spokeIndex) * (.pi / 6)
            root.addChildNode(spoke)
        }
        return root
    }

    private static func material(_ color: UIColor) -> SCNMaterial {
        let material = SCNMaterial()
        material.diffuse.contents = color
        material.locksAmbientWithDiffuse = true
        material.lightingModel = .blinn
        return material
    }
}

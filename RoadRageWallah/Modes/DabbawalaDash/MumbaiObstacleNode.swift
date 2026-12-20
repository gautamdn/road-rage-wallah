import SceneKit
import UIKit

enum MumbaiPickupKind: String, Equatable {
    case pothole
    case monsoonPuddle
    case kaaliPeeliTaxi
    case streetHandcart
    case cuttingChai
    case steelDabbaLock
    case lunchRush

    var isHazard: Bool {
        switch self {
        case .pothole, .monsoonPuddle, .kaaliPeeliTaxi, .streetHandcart:
            return true
        case .cuttingChai, .steelDabbaLock, .lunchRush:
            return false
        }
    }
}

/// Low-poly Mumbai hazards and power-ups that ride a single lane.
final class MumbaiObstacleNode: SCNNode {
    let kind: MumbaiPickupKind
    let lane: Int
    var consumed = false

    var hitDepth: Float {
        switch kind {
        case .kaaliPeeliTaxi:
            return 1.7
        case .streetHandcart:
            return 1.35
        case .pothole, .monsoonPuddle:
            return 1.05
        case .cuttingChai, .steelDabbaLock, .lunchRush:
            return 0.95
        }
    }

    init(kind: MumbaiPickupKind, lane: Int) {
        self.kind = kind
        self.lane = InputController.clampLane(lane)
        super.init()
        name = kind.rawValue
        build()
    }

    required init?(coder: NSCoder) {
        fatalError("init(coder:) has not been implemented")
    }

    func collect() {
        consumed = true
        runAction(
            SCNAction.sequence([
                SCNAction.group([
                    SCNAction.scale(to: 1.35, duration: 0.12),
                    SCNAction.fadeOut(duration: 0.18)
                ]),
                SCNAction.removeFromParentNode()
            ])
        )
    }

    func tickSway(time: Float) {
        switch kind {
        case .cuttingChai, .steelDabbaLock, .lunchRush:
            position.y = 0.55 + sin(time * 4 + Float(lane)) * 0.08
            eulerAngles.y = time * 1.6
        case .streetHandcart:
            eulerAngles.z = sin(time * 3) * 0.03
        default:
            break
        }
    }

    private func build() {
        switch kind {
        case .pothole:
            let hole = SCNNode(geometry: SCNCylinder(radius: 0.55, height: 0.04))
            hole.geometry?.firstMaterial = material(MumbaiPalette.pothole)
            hole.position = SCNVector3(0, 0.01, 0)
            addChildNode(hole)
            let rim = SCNNode(geometry: SCNTorus(ringRadius: 0.56, pipeRadius: 0.04))
            rim.geometry?.firstMaterial = material(UIColor(white: 0.22, alpha: 1))
            rim.position = SCNVector3(0, 0.03, 0)
            addChildNode(rim)
        case .monsoonPuddle:
            let puddle = SCNNode(geometry: SCNCylinder(radius: 0.7, height: 0.03))
            let mat = material(MumbaiPalette.puddle)
            mat.transparency = 0.72
            puddle.geometry?.firstMaterial = mat
            puddle.position = SCNVector3(0, 0.02, 0)
            addChildNode(puddle)
        case .kaaliPeeliTaxi:
            buildTaxi()
        case .streetHandcart:
            buildHandcart()
        case .cuttingChai:
            buildChai()
        case .steelDabbaLock:
            buildLock()
        case .lunchRush:
            buildLunch()
        }
    }

    private func buildTaxi() {
        let body = SCNNode(geometry: SCNBox(width: 1.35, height: 0.55, length: 2.3, chamferRadius: 0.08))
        body.geometry?.firstMaterial = material(MumbaiPalette.taxiBlack)
        body.position = SCNVector3(0, 0.48, 0)
        addChildNode(body)

        let cabin = SCNNode(geometry: SCNBox(width: 1.22, height: 0.48, length: 1.15, chamferRadius: 0.06))
        cabin.geometry?.firstMaterial = material(MumbaiPalette.taxiYellow)
        cabin.position = SCNVector3(0, 0.95, -0.1)
        addChildNode(cabin)

        let stripe = SCNNode(geometry: SCNBox(width: 1.38, height: 0.16, length: 2.32, chamferRadius: 0.02))
        stripe.geometry?.firstMaterial = material(MumbaiPalette.taxiYellow)
        stripe.position = SCNVector3(0, 0.52, 0)
        addChildNode(stripe)

        addWheel(x: -0.62, z: 0.7)
        addWheel(x: 0.62, z: 0.7)
        addWheel(x: -0.62, z: -0.7)
        addWheel(x: 0.62, z: -0.7)
    }

    private func buildHandcart() {
        let bed = SCNNode(geometry: SCNBox(width: 1.2, height: 0.12, length: 1.6, chamferRadius: 0.03))
        bed.geometry?.firstMaterial = material(UIColor(red: 0.62, green: 0.40, blue: 0.22, alpha: 1))
        bed.position = SCNVector3(0, 0.55, 0)
        addChildNode(bed)

        let crate = SCNNode(geometry: SCNBox(width: 0.9, height: 0.5, length: 0.8, chamferRadius: 0.04))
        crate.geometry?.firstMaterial = material(UIColor(red: 0.86, green: 0.58, blue: 0.22, alpha: 1))
        crate.position = SCNVector3(0, 0.86, 0.1)
        addChildNode(crate)

        let handle = SCNNode(geometry: SCNBox(width: 0.08, height: 0.08, length: 0.9, chamferRadius: 0.02))
        handle.geometry?.firstMaterial = material(MumbaiPalette.bikeFrame)
        handle.position = SCNVector3(0, 0.78, 1.05)
        addChildNode(handle)

        addWheel(x: -0.55, z: 0.45, radius: 0.28)
        addWheel(x: 0.55, z: 0.45, radius: 0.28)
    }

    private func buildChai() {
        let cup = SCNNode(geometry: SCNCylinder(radius: 0.18, height: 0.28))
        cup.geometry?.firstMaterial = material(UIColor(white: 0.95, alpha: 1))
        addChildNode(cup)
        let tea = SCNNode(geometry: SCNCylinder(radius: 0.15, height: 0.08))
        tea.geometry?.firstMaterial = material(MumbaiPalette.chai)
        tea.position = SCNVector3(0, 0.12, 0)
        addChildNode(tea)
        let steam = SCNNode(geometry: SCNSphere(radius: 0.08))
        steam.geometry?.firstMaterial = material(UIColor(white: 1, alpha: 0.7), emission: true)
        steam.position = SCNVector3(0, 0.28, 0)
        addChildNode(steam)
    }

    private func buildLock() {
        let body = SCNNode(geometry: SCNBox(width: 0.38, height: 0.32, length: 0.18, chamferRadius: 0.04))
        body.geometry?.firstMaterial = material(MumbaiPalette.lock, emission: true)
        addChildNode(body)
        let shackle = SCNNode(geometry: SCNTorus(ringRadius: 0.14, pipeRadius: 0.035))
        shackle.geometry?.firstMaterial = material(MumbaiPalette.steel)
        shackle.position = SCNVector3(0, 0.22, 0)
        addChildNode(shackle)
    }

    private func buildLunch() {
        let badge = SCNNode(geometry: SCNCylinder(radius: 0.28, height: 0.1))
        badge.geometry?.firstMaterial = material(MumbaiPalette.lunch, emission: true)
        addChildNode(badge)
        let mark = SCNNode(geometry: SCNBox(width: 0.12, height: 0.12, length: 0.12, chamferRadius: 0.02))
        mark.geometry?.firstMaterial = material(UIColor.white)
        mark.position = SCNVector3(0, 0.1, 0)
        addChildNode(mark)
    }

    private func addWheel(x: Float, z: Float, radius: CGFloat = 0.22) {
        let wheel = SCNNode(geometry: SCNCylinder(radius: radius, height: 0.12))
        wheel.geometry?.firstMaterial = material(UIColor(white: 0.08, alpha: 1))
        wheel.eulerAngles.z = Float.pi / 2
        wheel.position = SCNVector3(x, Float(radius), z)
        addChildNode(wheel)
    }

    private func material(_ color: UIColor, emission: Bool = false) -> SCNMaterial {
        let material = SCNMaterial()
        material.diffuse.contents = color
        material.locksAmbientWithDiffuse = true
        if emission {
            material.emission.contents = color
        }
        return material
    }
}

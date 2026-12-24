import SceneKit
import UIKit

enum NeighborhoodActorKind: Equatable {
    case pedestrian
    case cow
    case scooter
    case rival
}

/// Street life that can be nudged aside with a well-timed horn.
final class NeighborhoodActorNode: SCNNode {
    let kind: NeighborhoodActorKind
    var homeX: Float
    var homeZ: Float
    var wander: Float = 0
    var nudgedTimer: Float = 0
    var nudgeX: Float = 0
    var nudgeZ: Float = 0
    var racing = false

    init(kind: NeighborhoodActorKind, x: Float, z: Float) {
        self.kind = kind
        self.homeX = x
        self.homeZ = z
        super.init()
        name = "actor-\(kind)"
        position = SCNVector3(x, 0, z)
        build()
    }

    required init?(coder: NSCoder) {
        fatalError("init(coder:) has not been implemented")
    }

    var isBlocking: Bool {
        nudgedTimer <= 0
    }

    func nudge(awayFromX: Float, awayFromZ: Float) {
        let dx = position.x - awayFromX
        let dz = position.z - awayFromZ
        let length = max(hypot(dx, dz), 0.001)
        nudgeX = (dx / length) * 2.6
        nudgeZ = (dz / length) * 2.6
        nudgedTimer = 2.4
    }

    func tick(time: Float, dt: Float) {
        if nudgedTimer > 0 {
            nudgedTimer -= dt
            position.x += nudgeX * dt
            position.z += nudgeZ * dt
            return
        }
        switch kind {
        case .pedestrian:
            wander += dt * 0.7
            position.x = homeX + sin(wander) * 1.4
            position.z = homeZ + cos(wander * 0.6) * 0.4
            eulerAngles.y = wander
        case .cow:
            eulerAngles.y = sin(time * 0.4) * 0.15
        case .scooter:
            wander += dt * 0.35
            position.z = homeZ + sin(wander) * 1.1
        case .rival:
            break
        }
        position.y = kind == .cow ? 0 : sin(time * 6) * 0.02
    }

    private func build() {
        switch kind {
        case .pedestrian:
            buildPerson(kurta: UIColor(hex: 0xF4E7C8), pants: UIColor(hex: 0x3A4A78))
        case .cow:
            buildCow()
        case .scooter:
            buildScooter()
        case .rival:
            buildPerson(kurta: UIColor(hex: 0xF7F4EC), pants: UIColor(hex: 0xF3EFE4))
            let bike = SCNNode(geometry: SCNBox(width: 0.18, height: 0.08, length: 1.15, chamferRadius: 0.02))
            bike.geometry?.firstMaterial = matte(MumbaiPalette.bikeFrame)
            bike.position = SCNVector3(0, 0.42, 0)
            addChildNode(bike)
        }
    }

    private func buildPerson(kurta: UIColor, pants: UIColor) {
        let legs = SCNNode(geometry: SCNBox(width: 0.22, height: 0.55, length: 0.16, chamferRadius: 0.03))
        legs.geometry?.firstMaterial = matte(pants)
        legs.position = SCNVector3(0, 0.32, 0)
        addChildNode(legs)
        let torso = SCNNode(geometry: SCNBox(width: 0.32, height: 0.46, length: 0.2, chamferRadius: 0.04))
        torso.geometry?.firstMaterial = matte(kurta)
        torso.position = SCNVector3(0, 0.78, 0)
        addChildNode(torso)
        let head = SCNNode(geometry: SCNSphere(radius: 0.12))
        head.geometry?.firstMaterial = matte(MumbaiPalette.skin)
        head.position = SCNVector3(0, 1.12, 0)
        addChildNode(head)
    }

    private func buildCow() {
        let body = SCNNode(geometry: SCNBox(width: 0.7, height: 0.55, length: 1.35, chamferRadius: 0.12))
        body.geometry?.firstMaterial = matte(UIColor(hex: 0xF2E6C8))
        body.position = SCNVector3(0, 0.72, 0)
        addChildNode(body)
        let hump = SCNNode(geometry: SCNSphere(radius: 0.22))
        hump.geometry?.firstMaterial = matte(UIColor(hex: 0xE8D7B0))
        hump.position = SCNVector3(0, 1.02, 0.18)
        addChildNode(hump)
        let head = SCNNode(geometry: SCNBox(width: 0.32, height: 0.28, length: 0.38, chamferRadius: 0.06))
        head.geometry?.firstMaterial = matte(UIColor(hex: 0xEFE0BE))
        head.position = SCNVector3(0, 0.82, -0.78)
        addChildNode(head)
        for x: Float in [-0.22, 0.22] {
            for z: Float in [-0.38, 0.42] {
                let leg = SCNNode(geometry: SCNCylinder(radius: 0.07, height: 0.48))
                leg.geometry?.firstMaterial = matte(UIColor(hex: 0xD9C7A4))
                leg.position = SCNVector3(x, 0.24, z)
                addChildNode(leg)
            }
        }
    }

    private func buildScooter() {
        let body = SCNNode(geometry: SCNBox(width: 0.28, height: 0.22, length: 0.85, chamferRadius: 0.05))
        body.geometry?.firstMaterial = matte(UIColor(hex: 0xE23B4A))
        body.position = SCNVector3(0, 0.38, 0)
        addChildNode(body)
        let rider = SCNNode(geometry: SCNBox(width: 0.24, height: 0.42, length: 0.18, chamferRadius: 0.04))
        rider.geometry?.firstMaterial = matte(UIColor(hex: 0x3D8BFF))
        rider.position = SCNVector3(0, 0.72, 0.05)
        addChildNode(rider)
        for wz: Float in [-0.28, 0.30] {
            let wheel = SCNNode(geometry: SCNCylinder(radius: 0.14, height: 0.08))
            wheel.geometry?.firstMaterial = matte(UIColor(white: 0.08, alpha: 1))
            wheel.eulerAngles.z = Float.pi / 2
            wheel.position = SCNVector3(0, 0.14, wz)
            addChildNode(wheel)
        }
    }

    private func matte(_ color: UIColor) -> SCNMaterial {
        let material = SCNMaterial()
        material.diffuse.contents = color
        material.locksAmbientWithDiffuse = true
        return material
    }
}

final class TrafficLightNode: SCNNode {
    private let redLamp = SCNNode()
    private let greenLamp = SCNNode()

    override init() {
        super.init()
        name = "traffic-light"
        let pole = SCNNode(geometry: SCNCylinder(radius: 0.07, height: 3.4))
        pole.geometry?.firstMaterial = matte(MumbaiPalette.lamp)
        pole.position = SCNVector3(0, 1.7, 0)
        addChildNode(pole)

        let box = SCNNode(geometry: SCNBox(width: 0.38, height: 0.92, length: 0.28, chamferRadius: 0.04))
        box.geometry?.firstMaterial = matte(UIColor(hex: 0x1C1A18))
        box.position = SCNVector3(0, 3.15, 0)
        addChildNode(box)

        redLamp.geometry = SCNSphere(radius: 0.12)
        redLamp.position = SCNVector3(0, 3.34, 0.16)
        addChildNode(redLamp)
        greenLamp.geometry = SCNSphere(radius: 0.12)
        greenLamp.position = SCNVector3(0, 2.96, 0.16)
        addChildNode(greenLamp)
        apply(phase: .red)
    }

    required init?(coder: NSCoder) {
        fatalError("init(coder:) has not been implemented")
    }

    func apply(phase: TrafficLightPhase) {
        redLamp.geometry?.firstMaterial = glow(phase == .red ? UIColor(hex: 0xE23B3B) : UIColor(hex: 0x4A2020))
        greenLamp.geometry?.firstMaterial = glow(phase == .green ? UIColor(hex: 0x2FCB6A) : UIColor(hex: 0x1C3A28))
    }

    private func matte(_ color: UIColor) -> SCNMaterial {
        let material = SCNMaterial()
        material.diffuse.contents = color
        material.locksAmbientWithDiffuse = true
        return material
    }

    private func glow(_ color: UIColor) -> SCNMaterial {
        let material = SCNMaterial()
        material.diffuse.contents = color
        material.emission.contents = color
        material.lightingModel = .constant
        return material
    }
}

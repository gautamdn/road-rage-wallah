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
    private var didSplash = false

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

    var hitHalfWidth: Float {
        switch kind {
        case .kaaliPeeliTaxi:
            return 1.05
        case .streetHandcart:
            return 0.95
        case .pothole:
            return 0.82
        case .monsoonPuddle:
            return 0.98
        case .cuttingChai, .steelDabbaLock, .lunchRush:
            return 0.88
        }
    }

    var pickupTint: UIColor {
        switch kind {
        case .cuttingChai:
            return MumbaiPalette.chaiGlow
        case .steelDabbaLock:
            return MumbaiPalette.lock
        case .lunchRush:
            return MumbaiPalette.lunch
        default:
            return .white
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

    func splashIfNeeded() {
        guard kind == .monsoonPuddle, !didSplash else { return }
        didSplash = true
        let particles = SCNParticleSystem()
        particles.birthRate = 180
        particles.emissionDuration = 0.12
        particles.particleLifeSpan = 0.45
        particles.particleSize = 0.06
        particles.particleColor = UIColor(hex: 0xB9E4FF, alpha: 0.9)
        particles.spreadingAngle = 70
        particles.particleVelocity = 1.8
        particles.particleVelocityVariation = 0.6
        particles.acceleration = SCNVector3(0, -3.2, 0)
        particles.blendMode = .additive
        particles.emitterShape = SCNSphere(radius: 0.35)
        particles.particleImage = MumbaiVFX.particleSprite
        addParticleSystem(particles)
    }

    func tickSway(time: Float) {
        switch kind {
        case .cuttingChai, .steelDabbaLock, .lunchRush:
            position.y = 0.55 + sin(time * 4 + Float(lane)) * 0.08
            eulerAngles.y = time * 1.6
        case .streetHandcart:
            eulerAngles.z = sin(time * 3) * 0.03
        case .kaaliPeeliTaxi:
            eulerAngles.y = sin(time * 1.4) * 0.015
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
            buildPuddle()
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

    private func buildPuddle() {
        let puddle = SCNNode(geometry: SCNCylinder(radius: 0.78, height: 0.025))
        let mat = SCNMaterial()
        mat.diffuse.contents = MumbaiPalette.puddle
        mat.metalness.contents = 0.85
        mat.roughness.contents = 0.08
        mat.transparency = 0.78
        mat.lightingModel = .physicallyBased
        puddle.geometry?.firstMaterial = mat
        puddle.position = SCNVector3(0, 0.02, 0)
        addChildNode(puddle)

        let highlight = SCNNode(geometry: SCNCylinder(radius: 0.28, height: 0.01))
        let shine = SCNMaterial()
        shine.diffuse.contents = UIColor.white.withAlphaComponent(0.35)
        shine.emission.contents = UIColor.white.withAlphaComponent(0.25)
        shine.lightingModel = .constant
        highlight.geometry?.firstMaterial = shine
        highlight.position = SCNVector3(-0.16, 0.04, -0.1)
        addChildNode(highlight)
    }

    private func buildTaxi() {
        let body = SCNNode(geometry: SCNBox(width: 1.38, height: 0.52, length: 2.35, chamferRadius: 0.08))
        body.geometry?.firstMaterial = material(MumbaiPalette.taxiBlack)
        body.position = SCNVector3(0, 0.48, 0)
        addChildNode(body)

        let cabin = SCNNode(geometry: SCNBox(width: 1.24, height: 0.50, length: 1.18, chamferRadius: 0.06))
        cabin.geometry?.firstMaterial = material(MumbaiPalette.taxiYellow)
        cabin.position = SCNVector3(0, 0.96, -0.08)
        addChildNode(cabin)

        let stripe = SCNNode(geometry: SCNBox(width: 1.40, height: 0.16, length: 2.36, chamferRadius: 0.02))
        stripe.geometry?.firstMaterial = material(MumbaiPalette.taxiYellow)
        stripe.position = SCNVector3(0, 0.54, 0)
        addChildNode(stripe)

        let windshield = SCNNode(geometry: SCNBox(width: 1.10, height: 0.32, length: 0.06, chamferRadius: 0.01))
        windshield.geometry?.firstMaterial = material(UIColor(hex: 0x8ED4F5, alpha: 0.85))
        windshield.position = SCNVector3(0, 0.98, -0.66)
        addChildNode(windshield)

        let topper = SCNNode(geometry: SCNBox(width: 0.62, height: 0.18, length: 0.28, chamferRadius: 0.03))
        topper.geometry?.firstMaterial = material(MumbaiPalette.taxiYellow, emission: true)
        topper.position = SCNVector3(0, 1.30, -0.05)
        addChildNode(topper)
        let taxiLabel = SCNNode(geometry: SCNPlane(width: 0.54, height: 0.14))
        let labelMat = SCNMaterial()
        labelMat.diffuse.contents = taxiTopperImage()
        labelMat.lightingModel = .constant
        taxiLabel.geometry?.firstMaterial = labelMat
        taxiLabel.position = SCNVector3(0, 1.30, 0.10)
        addChildNode(taxiLabel)

        addLamp(x: -0.42, y: 0.46, z: -1.16, color: UIColor(hex: 0xFFF4C2))
        addLamp(x: 0.42, y: 0.46, z: -1.16, color: UIColor(hex: 0xFFF4C2))
        addLamp(x: -0.42, y: 0.46, z: 1.16, color: UIColor(hex: 0xE23B3B))
        addLamp(x: 0.42, y: 0.46, z: 1.16, color: UIColor(hex: 0xE23B3B))

        let plate = SCNNode(geometry: SCNPlane(width: 0.46, height: 0.18))
        let plateMat = SCNMaterial()
        plateMat.diffuse.contents = MumbaiSignage.taxiPlateImage()
        plateMat.lightingModel = .constant
        plate.geometry?.firstMaterial = plateMat
        plate.position = SCNVector3(0, 0.34, 1.19)
        addChildNode(plate)

        addWheel(x: -0.64, z: 0.72)
        addWheel(x: 0.64, z: 0.72)
        addWheel(x: -0.64, z: -0.72)
        addWheel(x: 0.64, z: -0.72)
    }

    private func buildHandcart() {
        let bed = SCNNode(geometry: SCNBox(width: 1.25, height: 0.10, length: 1.65, chamferRadius: 0.02))
        bed.geometry?.firstMaterial = material(MumbaiPalette.wood)
        bed.position = SCNVector3(0, 0.52, 0)
        addChildNode(bed)

        for i in 0..<4 {
            let slat = SCNNode(geometry: SCNBox(width: 1.22, height: 0.03, length: 0.08, chamferRadius: 0.004))
            slat.geometry?.firstMaterial = material(UIColor(hex: 0x6E4520))
            slat.position = SCNVector3(0, 0.58, -0.6 + Float(i) * 0.38)
            addChildNode(slat)
        }

        let produce: [(UIColor, Float, Float, Float)] = [
            (UIColor(hex: 0xE23B3B), -0.28, 0.78, -0.2),
            (UIColor(hex: 0xF2C230), 0.18, 0.80, -0.05),
            (UIColor(hex: 0x3CB54A), -0.05, 0.86, 0.22),
            (UIColor(hex: 0xF08A2A), 0.30, 0.76, 0.28),
            (UIColor(hex: 0xC43B8A), -0.32, 0.74, 0.30),
            (UIColor(hex: 0x7BC043), 0.02, 0.92, 0.02)
        ]
        for item in produce {
            let fruit = SCNNode(geometry: SCNSphere(radius: 0.13))
            fruit.geometry?.firstMaterial = material(item.0)
            fruit.position = SCNVector3(item.1, item.2, item.3)
            addChildNode(fruit)
        }

        let handle = SCNNode(geometry: SCNBox(width: 0.08, height: 0.08, length: 0.95, chamferRadius: 0.02))
        handle.geometry?.firstMaterial = material(MumbaiPalette.wood)
        handle.position = SCNVector3(0, 0.78, 1.08)
        addChildNode(handle)

        addWheel(x: -0.58, z: 0.42, radius: 0.30)
        addWheel(x: 0.58, z: 0.42, radius: 0.30)
    }

    private func buildChai() {
        let glass = SCNNode(geometry: SCNCylinder(radius: 0.16, height: 0.34))
        let glassMat = SCNMaterial()
        glassMat.diffuse.contents = UIColor.white.withAlphaComponent(0.35)
        glassMat.transparency = 0.55
        glassMat.lightingModel = .physicallyBased
        glassMat.metalness.contents = 0.1
        glassMat.roughness.contents = 0.05
        glass.geometry?.firstMaterial = glassMat
        addChildNode(glass)

        let tea = SCNNode(geometry: SCNCylinder(radius: 0.13, height: 0.18))
        tea.geometry?.firstMaterial = material(MumbaiPalette.chai, emission: true)
        tea.position = SCNVector3(0, -0.04, 0)
        addChildNode(tea)

        let halo = SCNNode(geometry: SCNTorus(ringRadius: 0.28, pipeRadius: 0.025))
        halo.geometry?.firstMaterial = material(MumbaiPalette.chaiGlow, emission: true)
        halo.position = SCNVector3(0, 0.02, 0)
        addChildNode(halo)

        for i in 0..<5 {
            let spark = SCNNode(geometry: SCNSphere(radius: 0.035))
            spark.geometry?.firstMaterial = material(MumbaiPalette.chaiGlow, emission: true)
            let angle = Float(i) * (.pi * 2 / 5)
            spark.position = SCNVector3(cos(angle) * 0.26, 0.18, sin(angle) * 0.26)
            addChildNode(spark)
        }
    }

    private func buildLock() {
        let dabba = SCNNode(geometry: SCNCylinder(radius: 0.22, height: 0.16))
        dabba.geometry?.firstMaterial = metal(MumbaiPalette.steel)
        addChildNode(dabba)
        let glow = SCNNode(geometry: SCNTorus(ringRadius: 0.30, pipeRadius: 0.03))
        glow.geometry?.firstMaterial = material(MumbaiPalette.lock, emission: true)
        addChildNode(glow)
        let shackle = SCNNode(geometry: SCNTorus(ringRadius: 0.12, pipeRadius: 0.03))
        shackle.geometry?.firstMaterial = metal(MumbaiPalette.steelLid)
        shackle.position = SCNVector3(0, 0.18, 0)
        addChildNode(shackle)
        let body = SCNNode(geometry: SCNBox(width: 0.22, height: 0.16, length: 0.10, chamferRadius: 0.03))
        body.geometry?.firstMaterial = material(MumbaiPalette.lock, emission: true)
        body.position = SCNVector3(0, 0.08, 0.16)
        addChildNode(body)
    }

    private func buildLunch() {
        let badge = SCNNode(geometry: SCNCylinder(radius: 0.30, height: 0.1))
        badge.geometry?.firstMaterial = material(MumbaiPalette.lunch, emission: true)
        addChildNode(badge)
        let ring = SCNNode(geometry: SCNTorus(ringRadius: 0.34, pipeRadius: 0.03))
        ring.geometry?.firstMaterial = material(MumbaiPalette.saffron, emission: true)
        addChildNode(ring)
        let dabba = SCNNode(geometry: SCNCylinder(radius: 0.12, height: 0.16))
        dabba.geometry?.firstMaterial = metal(MumbaiPalette.steel)
        dabba.position = SCNVector3(0, 0.12, 0)
        addChildNode(dabba)
    }

    private func addWheel(x: Float, z: Float, radius: CGFloat = 0.22) {
        let wheel = SCNNode(geometry: SCNCylinder(radius: radius, height: 0.12))
        wheel.geometry?.firstMaterial = material(UIColor(white: 0.08, alpha: 1))
        wheel.eulerAngles.z = Float.pi / 2
        wheel.position = SCNVector3(x, Float(radius), z)
        addChildNode(wheel)
        let hub = SCNNode(geometry: SCNCylinder(radius: radius * 0.35, height: 0.13))
        hub.geometry?.firstMaterial = metal(MumbaiPalette.steelLid)
        hub.eulerAngles.z = Float.pi / 2
        hub.position = SCNVector3(x, Float(radius), z)
        addChildNode(hub)
    }

    private func addLamp(x: Float, y: Float, z: Float, color: UIColor) {
        let lamp = SCNNode(geometry: SCNSphere(radius: 0.08))
        lamp.geometry?.firstMaterial = material(color, emission: true)
        lamp.position = SCNVector3(x, y, z)
        addChildNode(lamp)
    }

    private func taxiTopperImage() -> UIImage {
        let size = CGSize(width: 256, height: 64)
        return UIGraphicsImageRenderer(size: size).image { context in
            UIColor(hex: 0xF5C518).setFill()
            context.fill(CGRect(origin: .zero, size: size))
            let paragraph = NSMutableParagraphStyle()
            paragraph.alignment = .center
            let attrs: [NSAttributedString.Key: Any] = [
                .font: UIFont.systemFont(ofSize: 36, weight: .black),
                .foregroundColor: UIColor.black,
                .paragraphStyle: paragraph
            ]
            ("TAXI" as NSString).draw(in: CGRect(x: 0, y: 12, width: size.width, height: 42), withAttributes: attrs)
        }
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

    private func metal(_ color: UIColor) -> SCNMaterial {
        let material = SCNMaterial()
        material.diffuse.contents = color
        material.metalness.contents = 0.86
        material.roughness.contents = 0.24
        material.lightingModel = .physicallyBased
        return material
    }
}

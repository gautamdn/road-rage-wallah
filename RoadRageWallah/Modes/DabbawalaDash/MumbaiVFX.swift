import SceneKit
import UIKit

enum MumbaiVFX {
    static var particleSprite: UIImage { particleImage }

    private static let particleImage: UIImage = {
        let size = CGSize(width: 32, height: 32)
        return UIGraphicsImageRenderer(size: size).image { context in
            let colors = [UIColor.white.cgColor, UIColor.white.withAlphaComponent(0).cgColor]
            let gradient = CGGradient(
                colorsSpace: CGColorSpaceCreateDeviceRGB(),
                colors: colors as CFArray,
                locations: [0, 1]
            )!
            context.cgContext.drawRadialGradient(
                gradient,
                startCenter: CGPoint(x: 16, y: 16),
                startRadius: 0,
                endCenter: CGPoint(x: 16, y: 16),
                endRadius: 16,
                options: []
            )
        }
    }()

    static func pickupBurst(at position: SCNVector3, color: UIColor, in root: SCNNode) {
        burst(
            at: position,
            in: root,
            color: color,
            birthRate: 220,
            life: 0.38,
            size: 0.07,
            velocity: 2.4,
            gravity: -1.4
        )
    }

    static func landingDust(at position: SCNVector3, in root: SCNNode) {
        burst(
            at: SCNVector3(position.x, 0.08, position.z),
            in: root,
            color: UIColor(hex: 0xCDB892, alpha: 0.9),
            birthRate: 160,
            life: 0.42,
            size: 0.09,
            velocity: 1.5,
            gravity: -0.6,
            spreading: 80,
            additive: false
        )
    }

    static func impactDust(at position: SCNVector3, in root: SCNNode) {
        burst(
            at: SCNVector3(position.x, 0.06, position.z),
            in: root,
            color: UIColor(hex: 0x8A8175, alpha: 0.95),
            birthRate: 140,
            life: 0.36,
            size: 0.08,
            velocity: 1.7,
            gravity: -1.1
        )
    }

    static func crashBurst(at position: SCNVector3, in root: SCNNode) {
        burst(
            at: SCNVector3(position.x, 0.7, position.z),
            in: root,
            color: UIColor(hex: 0xF5C518),
            birthRate: 280,
            life: 0.55,
            size: 0.1,
            velocity: 3.2,
            gravity: -2.4
        )
        burst(
            at: SCNVector3(position.x, 0.5, position.z),
            in: root,
            color: UIColor(white: 0.92, alpha: 1),
            birthRate: 160,
            life: 0.4,
            size: 0.06,
            velocity: 2.4,
            gravity: -1.6
        )
    }

    static func makeSpeedStreaks() -> SCNParticleSystem {
        let particles = SCNParticleSystem()
        particles.birthRate = 0
        particles.particleLifeSpan = 0.28
        particles.particleLifeSpanVariation = 0.08
        particles.particleSize = 0.035
        particles.particleSizeVariation = 0.02
        particles.particleColor = UIColor.white.withAlphaComponent(0.42)
        particles.particleVelocity = 18
        particles.particleVelocityVariation = 6
        particles.spreadingAngle = 8
        particles.emittingDirection = SCNVector3(0, 0, 1)
        particles.emitterShape = SCNBox(width: 7.2, height: 3.4, length: 0.2, chamferRadius: 0)
        particles.blendMode = .additive
        particles.isLightingEnabled = false
        particles.orientationMode = .free
        particles.stretchFactor = 0.35
        particles.particleImage = particleImage
        return particles
    }

    private static func burst(
        at position: SCNVector3,
        in root: SCNNode,
        color: UIColor,
        birthRate: CGFloat,
        life: CGFloat,
        size: CGFloat,
        velocity: CGFloat,
        gravity: CGFloat,
        spreading: CGFloat = 55,
        additive: Bool = true
    ) {
        let node = SCNNode()
        node.position = position
        root.addChildNode(node)

        let particles = SCNParticleSystem()
        particles.birthRate = birthRate
        particles.emissionDuration = 0.08
        particles.loops = false
        particles.particleLifeSpan = life
        particles.particleLifeSpanVariation = life * 0.25
        particles.particleSize = size
        particles.particleSizeVariation = size * 0.4
        particles.particleColor = color
        particles.spreadingAngle = spreading
        particles.particleVelocity = velocity
        particles.particleVelocityVariation = velocity * 0.35
        particles.acceleration = SCNVector3(0, gravity, 0)
        particles.blendMode = additive ? .additive : .alpha
        particles.isLightingEnabled = false
        particles.particleImage = particleImage
        node.addParticleSystem(particles)

        node.runAction(
            SCNAction.sequence([
                SCNAction.wait(duration: TimeInterval(life + 0.2)),
                SCNAction.removeFromParentNode()
            ])
        )
    }
}

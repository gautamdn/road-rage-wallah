import QuartzCore
import SceneKit
import UIKit

/// Builds looping bright low-poly Mumbai street segments and scrolls them toward the camera.
final class MumbaiStreetBuilder {
    let segmentLength: Float = 16
    let segmentCount = 8

    private var rng = SystemRandomNumberGenerator()

    func populate(into root: SCNNode, segments: inout [SCNNode]) {
        segments.removeAll()
        for index in 0..<segmentCount {
            let segment = makeSegment(index: index)
            segment.position = SCNVector3(0, 0, Float(index) * -segmentLength + 8)
            root.addChildNode(segment)
            segments.append(segment)
        }
    }

    func scroll(segments: [SCNNode], dz: Float, recycleZ: Float) {
        let span = Float(segments.count) * segmentLength
        for segment in segments {
            segment.position.z += dz
            swayPalms(on: segment)
            if segment.position.z > recycleZ {
                segment.position.z -= span
                restyle(segment)
            }
        }
    }

    private func makeSegment(index: Int) -> SCNNode {
        let root = SCNNode()
        root.name = "mumbai-segment-\(index)"

        let road = SCNNode(geometry: SCNBox(width: 8.0, height: 0.08, length: CGFloat(segmentLength), chamferRadius: 0))
        road.geometry?.firstMaterial = material(MumbaiPalette.asphalt)
        road.position = SCNVector3(0, -0.04, 0)
        root.addChildNode(road)

        for laneMarkX: Float in [-1.2, 1.2] {
            var z: Float = -segmentLength / 2 + 1.2
            while z < segmentLength / 2 {
                let dash = SCNNode(geometry: SCNBox(width: 0.12, height: 0.02, length: 1.4, chamferRadius: 0))
                dash.geometry?.firstMaterial = material(MumbaiPalette.lanePaint)
                dash.position = SCNVector3(laneMarkX, 0.02, z)
                root.addChildNode(dash)
                z += 2.6
            }
        }

        addCurb(to: root, x: -4.35)
        addCurb(to: root, x: 4.35)
        addSidewalk(to: root, x: -6.3)
        addSidewalk(to: root, x: 6.3)

        addStorefront(to: root, x: -8.4, z: -3.2, facingRight: true)
        addStorefront(to: root, x: -8.4, z: 3.4, facingRight: true)
        addStorefront(to: root, x: 8.4, z: -2.6, facingRight: false)
        addStorefront(to: root, x: 8.4, z: 3.8, facingRight: false)

        addPalm(to: root, x: -5.5, z: -5.5)
        addPalm(to: root, x: 5.5, z: 5.2)
        addLamp(to: root, x: -4.7, z: 0.4)
        addLamp(to: root, x: 4.7, z: -4.8)
        addBanner(to: root)
        return root
    }

    private func restyle(_ segment: SCNNode) {
        for child in segment.childNodes where child.name == "storefront" {
            child.geometry?.firstMaterial?.diffuse.contents = MumbaiPalette.storefronts.randomElement(using: &rng)
        }
    }

    private func addCurb(to root: SCNNode, x: Float) {
        let curb = SCNNode(geometry: SCNBox(width: 0.28, height: 0.18, length: CGFloat(segmentLength), chamferRadius: 0.02))
        curb.geometry?.firstMaterial = material(MumbaiPalette.curb)
        curb.position = SCNVector3(x, 0.05, 0)
        root.addChildNode(curb)
    }

    private func addSidewalk(to root: SCNNode, x: Float) {
        let walk = SCNNode(geometry: SCNBox(width: 2.4, height: 0.1, length: CGFloat(segmentLength), chamferRadius: 0))
        walk.geometry?.firstMaterial = material(MumbaiPalette.sidewalk)
        walk.position = SCNVector3(x, -0.02, 0)
        root.addChildNode(walk)
    }

    private func addStorefront(to root: SCNNode, x: Float, z: Float, facingRight: Bool) {
        let color = MumbaiPalette.storefronts.randomElement(using: &rng) ?? MumbaiPalette.saffron
        let height = CGFloat.random(in: 3.4...5.6, using: &rng)
        let building = SCNNode(geometry: SCNBox(width: 3.2, height: height, length: 4.4, chamferRadius: 0.04))
        building.name = "storefront"
        building.geometry?.firstMaterial = material(color)
        building.position = SCNVector3(x, Float(height) / 2, z)
        root.addChildNode(building)

        let awningColor = MumbaiPalette.awnings.randomElement(using: &rng) ?? MumbaiPalette.saffron
        let awning = SCNNode(geometry: SCNBox(width: 1.1, height: 0.08, length: 3.4, chamferRadius: 0.02))
        awning.geometry?.firstMaterial = material(awningColor)
        let awningX = facingRight ? x + 1.7 : x - 1.7
        awning.position = SCNVector3(awningX, 2.15, z)
        awning.eulerAngles.z = facingRight ? -0.18 : 0.18
        root.addChildNode(awning)

        for row in 0..<2 {
            for col in 0..<2 {
                let window = SCNNode(geometry: SCNBox(width: 0.08, height: 0.55, length: 0.7, chamferRadius: 0.01))
                window.geometry?.firstMaterial = material(UIColor(red: 0.55, green: 0.82, blue: 0.95, alpha: 1))
                let wx = facingRight ? x + 1.62 : x - 1.62
                window.position = SCNVector3(wx, 2.7 + Float(row) * 0.9, z - 1.0 + Float(col) * 1.8)
                root.addChildNode(window)
            }
        }

        let balcony = SCNNode(geometry: SCNBox(width: 0.7, height: 0.08, length: 2.2, chamferRadius: 0.02))
        balcony.geometry?.firstMaterial = material(MumbaiPalette.curb)
        balcony.position = SCNVector3(facingRight ? x + 1.85 : x - 1.85, 3.35, z)
        root.addChildNode(balcony)
    }

    private func addPalm(to root: SCNNode, x: Float, z: Float) {
        let palm = SCNNode()
        palm.name = "palm"
        palm.position = SCNVector3(x, 0, z)

        let trunk = SCNNode(geometry: SCNCylinder(radius: 0.12, height: 2.6))
        trunk.geometry?.firstMaterial = material(MumbaiPalette.palmTrunk)
        trunk.position = SCNVector3(0, 1.3, 0)
        palm.addChildNode(trunk)

        for i in 0..<5 {
            let leaf = SCNNode(geometry: SCNBox(width: 0.18, height: 0.06, length: 1.3, chamferRadius: 0.02))
            leaf.geometry?.firstMaterial = material(MumbaiPalette.palmLeaf)
            leaf.position = SCNVector3(0, 2.55, 0)
            leaf.eulerAngles.y = Float(i) * (.pi * 2 / 5)
            leaf.eulerAngles.x = 0.55
            palm.addChildNode(leaf)
        }
        root.addChildNode(palm)
    }

    private func addLamp(to root: SCNNode, x: Float, z: Float) {
        let pole = SCNNode(geometry: SCNCylinder(radius: 0.05, height: 2.8))
        pole.geometry?.firstMaterial = material(MumbaiPalette.lamp)
        pole.position = SCNVector3(x, 1.4, z)
        root.addChildNode(pole)

        let glow = SCNNode(geometry: SCNSphere(radius: 0.16))
        glow.geometry?.firstMaterial = material(MumbaiPalette.lampGlow, emission: true)
        glow.position = SCNVector3(x, 2.85, z)
        root.addChildNode(glow)
    }

    private func addBanner(to root: SCNNode) {
        let leftPole = SCNNode(geometry: SCNCylinder(radius: 0.04, height: 3.4))
        leftPole.geometry?.firstMaterial = material(MumbaiPalette.lamp)
        leftPole.position = SCNVector3(-4.6, 1.7, -7.2)
        root.addChildNode(leftPole)

        let rightPole = leftPole.clone()
        rightPole.position.x = 4.6
        root.addChildNode(rightPole)

        let banner = SCNNode(geometry: SCNBox(width: 9.0, height: 0.55, length: 0.06, chamferRadius: 0.02))
        banner.geometry?.firstMaterial = material(MumbaiPalette.saffron)
        banner.position = SCNVector3(0, 3.15, -7.2)
        root.addChildNode(banner)
    }

    private func swayPalms(on segment: SCNNode) {
        let t = Float(CACurrentMediaTime())
        for palm in segment.childNodes where palm.name == "palm" {
            palm.eulerAngles.z = sin(t * 1.4 + palm.position.x) * 0.06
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
}

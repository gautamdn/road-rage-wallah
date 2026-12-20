import QuartzCore
import SceneKit
import UIKit

/// Builds looping bright low-poly Mumbai street segments and scrolls them toward the camera.
final class MumbaiStreetBuilder {
    let segmentLength: Float = 16
    let segmentCount = 8

    private var rng = SystemRandomNumberGenerator()
    private var shopCursor = 0

    func populate(into root: SCNNode, segments: inout [SCNNode]) {
        segments.removeAll()
        shopCursor = 0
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
                let dash = SCNNode(geometry: SCNBox(width: 0.14, height: 0.02, length: 1.5, chamferRadius: 0))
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
        addPlant(to: root, x: -5.15, z: 1.6)
        addPlant(to: root, x: 5.15, z: -1.8)
        addLamp(to: root, x: -4.7, z: 0.4)
        addLamp(to: root, x: 4.7, z: -4.8)
        addBunting(to: root)
        return root
    }

    private func restyle(_ segment: SCNNode) {
        for child in segment.childNodes where child.name == "storefront" {
            let color = MumbaiPalette.storefronts.randomElement(using: &rng) ?? MumbaiPalette.saffron
            child.geometry?.firstMaterial?.diffuse.contents = color
            if let sign = child.childNode(withName: "sign", recursively: false) {
                let shop = nextShopName()
                sign.geometry?.firstMaterial?.diffuse.contents = MumbaiSignage.shopTexture(named: shop, fill: color)
            }
        }
    }

    private func addCurb(to root: SCNNode, x: Float) {
        let curb = SCNNode(geometry: SCNBox(width: 0.32, height: 0.22, length: CGFloat(segmentLength), chamferRadius: 0.02))
        curb.geometry?.firstMaterial = material(MumbaiPalette.curb)
        curb.position = SCNVector3(x, 0.07, 0)
        root.addChildNode(curb)
    }

    private func addSidewalk(to root: SCNNode, x: Float) {
        let walk = SCNNode(geometry: SCNBox(width: 2.5, height: 0.14, length: CGFloat(segmentLength), chamferRadius: 0))
        walk.geometry?.firstMaterial = material(MumbaiPalette.sidewalk)
        walk.position = SCNVector3(x, 0.02, 0)
        root.addChildNode(walk)
    }

    private func addStorefront(to root: SCNNode, x: Float, z: Float, facingRight: Bool) {
        let color = MumbaiPalette.storefronts.randomElement(using: &rng) ?? MumbaiPalette.saffron
        let height = CGFloat.random(in: 3.6...5.8, using: &rng)
        let building = SCNNode(geometry: SCNBox(width: 3.2, height: height, length: 4.4, chamferRadius: 0.04))
        building.name = "storefront"
        building.geometry?.firstMaterial = material(color)
        building.position = SCNVector3(x, Float(height) / 2, z)
        root.addChildNode(building)

        let shop = nextShopName()
        let sign = SCNNode(geometry: SCNPlane(width: 2.4, height: 0.72))
        sign.name = "sign"
        let signMaterial = SCNMaterial()
        signMaterial.diffuse.contents = MumbaiSignage.shopTexture(named: shop, fill: color)
        signMaterial.lightingModel = .constant
        sign.geometry?.firstMaterial = signMaterial
        let signX: Float = facingRight ? 1.62 : -1.62
        sign.position = SCNVector3(signX, 1.15, 0)
        sign.eulerAngles.y = facingRight ? Float.pi / 2 : -Float.pi / 2
        building.addChildNode(sign)

        let awningColor = MumbaiPalette.awnings.randomElement(using: &rng) ?? MumbaiPalette.saffron
        let awning = SCNNode(geometry: SCNBox(width: 1.2, height: 0.08, length: 3.5, chamferRadius: 0.02))
        awning.geometry?.firstMaterial = material(awningColor)
        let awningX = facingRight ? x + 1.75 : x - 1.75
        awning.position = SCNVector3(awningX, 2.22, z)
        awning.eulerAngles.z = facingRight ? -0.18 : 0.18
        root.addChildNode(awning)

        if shop == "REGAL CINEMA" {
            let marquee = SCNNode(geometry: SCNBox(width: 0.18, height: 0.28, length: 3.2, chamferRadius: 0.02))
            marquee.geometry?.firstMaterial = material(MumbaiPalette.saffron, emission: true)
            marquee.position = SCNVector3(facingRight ? x + 1.72 : x - 1.72, 2.55, z)
            root.addChildNode(marquee)
        }

        for row in 0..<2 {
            for col in 0..<2 {
                let window = SCNNode(geometry: SCNBox(width: 0.08, height: 0.55, length: 0.7, chamferRadius: 0.01))
                window.geometry?.firstMaterial = material(UIColor(hex: 0x8ED4F5), emission: true)
                let wx = facingRight ? x + 1.62 : x - 1.62
                window.position = SCNVector3(wx, 2.85 + Float(row) * 0.9, z - 1.0 + Float(col) * 1.8)
                root.addChildNode(window)
            }
        }

        let balcony = SCNNode(geometry: SCNBox(width: 0.7, height: 0.08, length: 2.2, chamferRadius: 0.02))
        balcony.geometry?.firstMaterial = material(MumbaiPalette.curb)
        balcony.position = SCNVector3(facingRight ? x + 1.85 : x - 1.85, 3.45, z)
        root.addChildNode(balcony)

        let cornice = SCNNode(geometry: SCNBox(width: 3.35, height: 0.16, length: 4.55, chamferRadius: 0.02))
        cornice.geometry?.firstMaterial = material(UIColor(hex: 0xF3E6C8))
        cornice.position = SCNVector3(x, Float(height) + 0.04, z)
        root.addChildNode(cornice)
    }

    private func addPalm(to root: SCNNode, x: Float, z: Float) {
        let palm = SCNNode()
        palm.name = "palm"
        palm.position = SCNVector3(x, 0, z)

        for i in 0..<5 {
            let ring = SCNNode(geometry: SCNCylinder(radius: 0.13 - CGFloat(i) * 0.008, height: 0.52))
            ring.geometry?.firstMaterial = material(MumbaiPalette.palmTrunk)
            ring.position = SCNVector3(0, 0.28 + Float(i) * 0.5, 0)
            palm.addChildNode(ring)
        }

        for i in 0..<6 {
            let leaf = SCNNode(geometry: SCNPyramid(width: 0.22, height: 1.35, length: 0.08))
            leaf.geometry?.firstMaterial = material(i.isMultiple(of: 2) ? MumbaiPalette.palmLeaf : UIColor(hex: 0x248A3C))
            leaf.position = SCNVector3(0, 2.62, 0)
            leaf.eulerAngles.y = Float(i) * (.pi * 2 / 6)
            leaf.eulerAngles.x = 0.72
            palm.addChildNode(leaf)
        }
        root.addChildNode(palm)
    }

    private func addPlant(to root: SCNNode, x: Float, z: Float) {
        let pot = SCNNode(geometry: SCNCylinder(radius: 0.16, height: 0.22))
        pot.geometry?.firstMaterial = material(UIColor(hex: 0xC45A32))
        pot.position = SCNVector3(x, 0.18, z)
        root.addChildNode(pot)
        let bush = SCNNode(geometry: SCNSphere(radius: 0.22))
        bush.geometry?.firstMaterial = material(MumbaiPalette.palmLeaf)
        bush.scale = SCNVector3(1, 0.8, 1)
        bush.position = SCNVector3(x, 0.40, z)
        root.addChildNode(bush)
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

    private func addBunting(to root: SCNNode) {
        let leftPole = SCNNode(geometry: SCNCylinder(radius: 0.04, height: 3.6))
        leftPole.geometry?.firstMaterial = material(MumbaiPalette.lamp)
        leftPole.position = SCNVector3(-4.6, 1.8, -7.2)
        root.addChildNode(leftPole)

        let rightPole = leftPole.clone()
        rightPole.position.x = 4.6
        root.addChildNode(rightPole)

        let cord = SCNNode(geometry: SCNBox(width: 9.1, height: 0.03, length: 0.03, chamferRadius: 0))
        cord.geometry?.firstMaterial = material(UIColor(hex: 0x3A2A18))
        cord.position = SCNVector3(0, 3.42, -7.2)
        root.addChildNode(cord)

        let flagCount = 11
        for i in 0..<flagCount {
            let color = MumbaiPalette.bunting[i % MumbaiPalette.bunting.count]
            let flag = SCNNode(geometry: SCNPyramid(width: 0.42, height: 0.48, length: 0.04))
            flag.geometry?.firstMaterial = material(color)
            let x = -4.2 + Float(i) * 0.84
            flag.position = SCNVector3(x, 3.16, -7.2)
            flag.eulerAngles.x = Float.pi
            root.addChildNode(flag)
        }
    }

    private func swayPalms(on segment: SCNNode) {
        let t = Float(CACurrentMediaTime())
        for palm in segment.childNodes where palm.name == "palm" {
            palm.eulerAngles.z = sin(t * 1.4 + palm.position.x) * 0.06
        }
    }

    private func nextShopName() -> String {
        let name = MumbaiSignage.shopNames[shopCursor % MumbaiSignage.shopNames.count]
        shopCursor += 1
        return name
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

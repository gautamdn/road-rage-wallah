import SceneKit
import UIKit

/// Builds a small open Mumbai neighborhood from the Stage 1 street palette:
/// asphalt, Art Deco storefronts, palms, lamps, and shop signs.
final class NeighborhoodWorldBuilder {
    private var rng = SystemRandomNumberGenerator()
    private var shopCursor = 0

    func populate(into root: SCNNode) {
        shopCursor = 0
        addGround(to: root)
        addRoads(to: root)
        addBlocks(to: root)
        addStreetFurniture(to: root)
        addEdgeSkyline(to: root)
        addClouds(to: root)
    }

    private func addGround(to root: SCNNode) {
        let ground = SCNNode(geometry: SCNBox(width: 118, height: 0.12, length: 118, chamferRadius: 0))
        ground.geometry?.firstMaterial = textured(MumbaiSignage.sidewalkTexture(), fallback: MumbaiPalette.sidewalk, scaleS: 18, scaleT: 18)
        ground.position = SCNVector3(40, -0.08, 40)
        root.addChildNode(ground)
    }

    private func addRoads(to root: SCNNode) {
        for z in NeighborhoodMap.streetsZ {
            addRoadStrip(to: root, x: 40, z: z, width: 94, length: NeighborhoodMap.roadHalfWidth * 2, alongX: true)
        }
        for x in NeighborhoodMap.streetsX {
            addRoadStrip(to: root, x: x, z: 40, width: NeighborhoodMap.roadHalfWidth * 2, length: 94, alongX: false)
        }
        addRoadStrip(
            to: root,
            x: NeighborhoodMap.gullyX,
            z: (NeighborhoodMap.gullyMinZ + NeighborhoodMap.gullyMaxZ) / 2,
            width: NeighborhoodMap.gullyHalfWidth * 2,
            length: NeighborhoodMap.gullyMaxZ - NeighborhoodMap.gullyMinZ + 2,
            alongX: false
        )
        addGullySign(to: root)
    }

    private func addRoadStrip(to root: SCNNode, x: Float, z: Float, width: Float, length: Float, alongX: Bool) {
        let span = alongX ? width : length
        let thickness = alongX ? length : width
        let road = SCNNode(
            geometry: SCNBox(
                width: CGFloat(alongX ? span : thickness),
                height: 0.08,
                length: CGFloat(alongX ? thickness : span),
                chamferRadius: 0
            )
        )
        road.geometry?.firstMaterial = textured(MumbaiSignage.asphaltTexture(), fallback: MumbaiPalette.asphalt, scaleS: 2.2, scaleT: 8)
        road.position = SCNVector3(x, -0.02, z)
        root.addChildNode(road)

        let dashCount = Int(span / 3.2)
        for i in 0..<dashCount {
            let dash = SCNNode(geometry: SCNBox(width: alongX ? 1.4 : 0.12, height: 0.02, length: alongX ? 0.12 : 1.4, chamferRadius: 0))
            dash.geometry?.firstMaterial = material(MumbaiPalette.lanePaint)
            let offset = -(span / 2) + 2.2 + Float(i) * 3.2
            dash.position = SCNVector3(alongX ? x + offset : x, 0.03, alongX ? z : z + offset)
            root.addChildNode(dash)
        }
    }

    private func addGullySign(to root: SCNNode) {
        let pole = SCNNode(geometry: SCNCylinder(radius: 0.05, height: 2.4))
        pole.geometry?.firstMaterial = material(MumbaiPalette.lamp)
        pole.position = SCNVector3(NeighborhoodMap.gullyX + 2.6, 1.2, 20)
        root.addChildNode(pole)

        let board = SCNNode(geometry: SCNPlane(width: 2.1, height: 0.55))
        let mat = SCNMaterial()
        mat.diffuse.contents = MumbaiSignage.shopTexture(named: "GULLY 4", fill: MumbaiPalette.saffron)
        mat.lightingModel = .constant
        board.geometry?.firstMaterial = mat
        board.position = SCNVector3(NeighborhoodMap.gullyX + 2.6, 2.35, 20)
        board.eulerAngles.y = Float.pi / 2
        root.addChildNode(board)
    }

    private func addBlocks(to root: SCNNode) {
        let blocks: [(Float, Float, Float, Float)] = [
            (0, 40, 0, 40),
            (40, 80, 0, 40),
            (0, 40, 40, 80),
            (40, 80, 40, 80)
        ]
        for (index, block) in blocks.enumerated() {
            fillBlock(root: root, minX: block.0, maxX: block.1, minZ: block.2, maxZ: block.3, index: index)
        }
    }

    private func fillBlock(root: SCNNode, minX: Float, maxX: Float, minZ: Float, maxZ: Float, index: Int) {
        let padMinX = minX + NeighborhoodMap.roadHalfWidth + 0.35
        let padMaxX = maxX - NeighborhoodMap.roadHalfWidth - 0.35
        let padMinZ = minZ + NeighborhoodMap.roadHalfWidth + 0.35
        let padMaxZ = maxZ - NeighborhoodMap.roadHalfWidth - 0.35
        let gullyCuts = abs(minX - 0) < 0.1 && abs(minZ - 0) < 0.1

        if gullyCuts {
            addPad(to: root, minX: padMinX, maxX: NeighborhoodMap.gullyX - NeighborhoodMap.gullyHalfWidth - 0.2, minZ: padMinZ, maxZ: padMaxZ)
            addPad(to: root, minX: NeighborhoodMap.gullyX + NeighborhoodMap.gullyHalfWidth + 0.2, maxX: padMaxX, minZ: padMinZ, maxZ: padMaxZ)
        } else {
            addPad(to: root, minX: padMinX, maxX: padMaxX, minZ: padMinZ, maxZ: padMaxZ)
        }

        let cx = (minX + maxX) / 2
        let cz = (minZ + maxZ) / 2
        addStorefront(to: root, x: cx - 7.2, z: minZ + 8.6, facing: .south, tall: index.isMultiple(of: 2))
        addStorefront(to: root, x: cx + 7.0, z: minZ + 8.6, facing: .south, tall: false)
        addStorefront(to: root, x: cx - 6.6, z: maxZ - 8.6, facing: .north, tall: true)
        addStorefront(to: root, x: cx + 7.4, z: maxZ - 8.6, facing: .north, tall: index.isMultiple(of: 2))
        if !gullyCuts {
            addStorefront(to: root, x: minX + 8.8, z: cz, facing: .west, tall: false)
            addStorefront(to: root, x: maxX - 8.8, z: cz, facing: .east, tall: true)
        } else {
            addStorefront(to: root, x: maxX - 8.8, z: cz - 4, facing: .east, tall: true)
            addStorefront(to: root, x: minX + 8.4, z: cz + 6, facing: .west, tall: false)
        }

        addPalm(to: root, x: minX + 6.2, z: minZ + 6.2)
        addPalm(to: root, x: maxX - 6.2, z: maxZ - 6.2)
        addPlant(to: root, x: cx, z: cz)
    }

    private func addPad(to root: SCNNode, minX: Float, maxX: Float, minZ: Float, maxZ: Float) {
        let width = max(maxX - minX, 1)
        let length = max(maxZ - minZ, 1)
        let pad = SCNNode(geometry: SCNBox(width: CGFloat(width), height: 0.16, length: CGFloat(length), chamferRadius: 0))
        pad.geometry?.firstMaterial = textured(MumbaiSignage.sidewalkTexture(), fallback: MumbaiPalette.sidewalk, scaleS: 4, scaleT: 4)
        pad.position = SCNVector3((minX + maxX) / 2, 0.02, (minZ + maxZ) / 2)
        root.addChildNode(pad)

        let curbN = SCNNode(geometry: SCNBox(width: CGFloat(width), height: 0.18, length: 0.22, chamferRadius: 0.02))
        curbN.geometry?.firstMaterial = textured(MumbaiSignage.curbTexture(), fallback: MumbaiPalette.curb, scaleS: 1, scaleT: 2)
        curbN.position = SCNVector3((minX + maxX) / 2, 0.08, minZ)
        root.addChildNode(curbN)
        let curbS = curbN.clone()
        curbS.position.z = maxZ
        root.addChildNode(curbS)
    }

    private enum Facade {
        case north, south, east, west
    }

    private func addStorefront(to root: SCNNode, x: Float, z: Float, facing: Facade, tall: Bool) {
        let color = MumbaiPalette.storefronts.randomElement(using: &rng) ?? MumbaiPalette.saffron
        let height: CGFloat = tall ? CGFloat.random(in: 5.4...7.2, using: &rng) : CGFloat.random(in: 3.8...5.2, using: &rng)
        let alongStreet: CGFloat = 7.2
        let depth: CGFloat = 6.4
        let width: CGFloat
        let length: CGFloat
        switch facing {
        case .north, .south:
            width = alongStreet
            length = depth
        case .east, .west:
            width = depth
            length = alongStreet
        }

        let building = SCNNode(geometry: SCNBox(width: width, height: height, length: length, chamferRadius: 0.05))
        building.geometry?.firstMaterial = material(color)
        building.position = SCNVector3(x, Float(height) / 2, z)
        root.addChildNode(building)

        let shop = nextShopName()
        let sign = SCNNode(geometry: SCNPlane(width: 2.6, height: 0.7))
        let signMaterial = SCNMaterial()
        signMaterial.diffuse.contents = MumbaiSignage.shopTexture(named: shop, fill: color)
        signMaterial.lightingModel = .constant
        sign.geometry?.firstMaterial = signMaterial
        switch facing {
        case .south:
            sign.position = SCNVector3(0, 1.2, Float(length) / 2 + 0.02)
        case .north:
            sign.position = SCNVector3(0, 1.2, -Float(length) / 2 - 0.02)
            sign.eulerAngles.y = Float.pi
        case .east:
            sign.position = SCNVector3(Float(width) / 2 + 0.02, 1.2, 0)
            sign.eulerAngles.y = Float.pi / 2
        case .west:
            sign.position = SCNVector3(-Float(width) / 2 - 0.02, 1.2, 0)
            sign.eulerAngles.y = -Float.pi / 2
        }
        building.addChildNode(sign)

        let awningColor = MumbaiPalette.awnings.randomElement(using: &rng) ?? MumbaiPalette.saffron
        let awning = SCNNode(geometry: SCNBox(width: facing == .east || facing == .west ? 1.15 : 5.4, height: 0.08, length: facing == .east || facing == .west ? 5.4 : 1.15, chamferRadius: 0.02))
        awning.geometry?.firstMaterial = material(awningColor)
        switch facing {
        case .south:
            awning.position = SCNVector3(x, 2.28, z + Float(length) / 2 + 0.45)
            awning.eulerAngles.x = 0.18
        case .north:
            awning.position = SCNVector3(x, 2.28, z - Float(length) / 2 - 0.45)
            awning.eulerAngles.x = -0.18
        case .east:
            awning.position = SCNVector3(x + Float(width) / 2 + 0.45, 2.28, z)
            awning.eulerAngles.z = -0.18
        case .west:
            awning.position = SCNVector3(x - Float(width) / 2 - 0.45, 2.28, z)
            awning.eulerAngles.z = 0.18
        }
        root.addChildNode(awning)

        for row in 0..<2 {
            for col in 0..<2 {
                let window = SCNNode(geometry: SCNBox(width: 0.08, height: 0.55, length: 0.7, chamferRadius: 0.01))
                window.geometry?.firstMaterial = material(UIColor(hex: 0x8ED4F5), emission: true)
                let wy = 2.9 + Float(row) * 0.95
                switch facing {
                case .south:
                    window.position = SCNVector3(x - 1.6 + Float(col) * 3.1, wy, z + Float(length) / 2 + 0.02)
                    window.eulerAngles.y = Float.pi / 2
                case .north:
                    window.position = SCNVector3(x - 1.6 + Float(col) * 3.1, wy, z - Float(length) / 2 - 0.02)
                    window.eulerAngles.y = Float.pi / 2
                case .east:
                    window.position = SCNVector3(x + Float(width) / 2 + 0.02, wy, z - 1.6 + Float(col) * 3.1)
                case .west:
                    window.position = SCNVector3(x - Float(width) / 2 - 0.02, wy, z - 1.6 + Float(col) * 3.1)
                }
                root.addChildNode(window)
            }
        }

        let cornice = SCNNode(geometry: SCNBox(width: width + 0.18, height: 0.16, length: length + 0.18, chamferRadius: 0.02))
        cornice.geometry?.firstMaterial = material(UIColor(hex: 0xF3E6C8))
        cornice.position = SCNVector3(x, Float(height) + 0.04, z)
        root.addChildNode(cornice)
    }

    private func addStreetFurniture(to root: SCNNode) {
        for x in NeighborhoodMap.streetsX {
            for z in NeighborhoodMap.streetsZ {
                addLamp(to: root, x: x + 5.1, z: z + 5.1)
                addLamp(to: root, x: x - 5.1, z: z - 5.1)
            }
        }
        addBunting(to: root, z: 40)
        addParkedTaxi(to: root, x: 5.4, z: 28, yaw: 0.1)
        addParkedTaxi(to: root, x: 74.6, z: 52, yaw: Float.pi)
        addCrate(to: root, x: 6.2, z: 46)
        addHydrant(to: root, x: 34.6, z: 45.4)
        addHydrant(to: root, x: 45.5, z: 74.4)
        addScooterProp(to: root, x: -5.3, z: 33)
        addScooterProp(to: root, x: 85.2, z: 18)
    }

    private func addEdgeSkyline(to root: SCNNode) {
        let placements: [(Float, Float, Float)] = [
            (-16, -14, 11), (40, -18, 14), (96, -12, 10),
            (-18, 40, 13), (98, 42, 12),
            (-14, 96, 9), (42, 100, 15), (94, 94, 11)
        ]
        for item in placements {
            let height = CGFloat(item.2)
            let tower = SCNNode(geometry: SCNBox(width: 8, height: height, length: 8, chamferRadius: 0.04))
            tower.geometry?.firstMaterial = material(UIColor(hex: 0xD7C7A4))
            tower.position = SCNVector3(item.0, Float(height) / 2, item.1)
            root.addChildNode(tower)
        }
    }

    private func addClouds(to root: SCNNode) {
        let placements: [(Float, Float, Float, Float)] = [
            (8, 16, 10, 1.2),
            (52, 18, -8, 1.4),
            (78, 17, 60, 1.1),
            (20, 19, 88, 1.3)
        ]
        for item in placements {
            let cloud = MumbaiSignage.makeCloud(scale: item.3)
            cloud.position = SCNVector3(item.0, item.1, item.2)
            root.addChildNode(cloud)
        }
    }

    private func addPalm(to root: SCNNode, x: Float, z: Float) {
        let palm = SCNNode()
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

    private func addBunting(to root: SCNNode, z: Float) {
        let leftPole = SCNNode(geometry: SCNCylinder(radius: 0.04, height: 3.6))
        leftPole.geometry?.firstMaterial = material(MumbaiPalette.lamp)
        leftPole.position = SCNVector3(-4.6, 1.8, z)
        root.addChildNode(leftPole)
        let rightPole = leftPole.clone()
        rightPole.position.x = 84.6
        root.addChildNode(rightPole)
        let cord = SCNNode(geometry: SCNBox(width: 89, height: 0.03, length: 0.03, chamferRadius: 0))
        cord.geometry?.firstMaterial = material(UIColor(hex: 0x3A2A18))
        cord.position = SCNVector3(40, 3.42, z)
        root.addChildNode(cord)
        for i in 0..<22 {
            let color = MumbaiPalette.bunting[i % MumbaiPalette.bunting.count]
            let flag = SCNNode(geometry: SCNPyramid(width: 0.42, height: 0.48, length: 0.04))
            flag.geometry?.firstMaterial = material(color)
            flag.position = SCNVector3(2 + Float(i) * 3.6, 3.16, z)
            flag.eulerAngles.x = Float.pi
            root.addChildNode(flag)
        }
    }

    private func addParkedTaxi(to root: SCNNode, x: Float, z: Float, yaw: Float) {
        let taxi = MumbaiObstacleNode(kind: .kaaliPeeliTaxi, lane: 1)
        taxi.position = SCNVector3(x, 0, z)
        taxi.eulerAngles.y = yaw
        root.addChildNode(taxi)
    }

    private func addCrate(to root: SCNNode, x: Float, z: Float) {
        let crate = SCNNode(geometry: SCNBox(width: 0.42, height: 0.36, length: 0.42, chamferRadius: 0.02))
        crate.geometry?.firstMaterial = material(MumbaiPalette.wood)
        crate.position = SCNVector3(x, 0.28, z)
        root.addChildNode(crate)
    }

    private func addHydrant(to root: SCNNode, x: Float, z: Float) {
        let body = SCNNode(geometry: SCNCylinder(radius: 0.09, height: 0.38))
        body.geometry?.firstMaterial = material(UIColor(hex: 0xD23A32))
        body.position = SCNVector3(x, 0.28, z)
        root.addChildNode(body)
    }

    private func addScooterProp(to root: SCNNode, x: Float, z: Float) {
        let body = SCNNode(geometry: SCNBox(width: 0.28, height: 0.22, length: 0.85, chamferRadius: 0.05))
        body.geometry?.firstMaterial = material(UIColor(hex: 0x3D8BFF))
        body.position = SCNVector3(x, 0.38, z)
        root.addChildNode(body)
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
            material.lightingModel = .constant
        }
        return material
    }

    private func textured(_ image: UIImage, fallback: UIColor, scaleS: Float, scaleT: Float) -> SCNMaterial {
        let material = SCNMaterial()
        material.diffuse.contents = image
        material.diffuse.wrapS = .repeat
        material.diffuse.wrapT = .repeat
        material.diffuse.contentsTransform = SCNMatrix4MakeScale(scaleS, scaleT, 1)
        material.locksAmbientWithDiffuse = true
        material.lightingModel = .blinn
        if image.size == .zero {
            material.diffuse.contents = fallback
        }
        return material
    }
}

enum NeighborhoodMarkerFactory {
    static func makeStopMarker(kind: DeliveryStopKind) -> SCNNode {
        let root = SCNNode()
        let color = kind == .pickup ? MumbaiPalette.saffron : UIColor(hex: 0x2FCB6A)
        let ring = SCNNode(geometry: SCNTorus(ringRadius: 1.15, pipeRadius: 0.07))
        ring.geometry?.firstMaterial = glow(color)
        ring.position = SCNVector3(0, 0.08, 0)
        root.addChildNode(ring)

        let pillar = SCNNode(geometry: SCNCylinder(radius: 0.08, height: 2.4))
        pillar.geometry?.firstMaterial = glow(color)
        pillar.position = SCNVector3(0, 1.2, 0)
        root.addChildNode(pillar)

        let dabba = SCNNode(geometry: SCNCylinder(radius: 0.28, height: 0.22))
        dabba.geometry?.firstMaterial = glow(kind == .pickup ? MumbaiPalette.steel : color)
        dabba.position = SCNVector3(0, 2.5, 0)
        root.addChildNode(dabba)
        return root
    }

    static func makeChai() -> SCNNode {
        MumbaiObstacleNode(kind: .cuttingChai, lane: 1)
    }

    static func makeLock() -> SCNNode {
        MumbaiObstacleNode(kind: .steelDabbaLock, lane: 1)
    }

    private static func glow(_ color: UIColor) -> SCNMaterial {
        let material = SCNMaterial()
        material.diffuse.contents = color
        material.emission.contents = color
        material.lightingModel = .constant
        return material
    }
}

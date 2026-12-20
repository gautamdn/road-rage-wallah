import SceneKit
import UIKit

enum MumbaiSignage {
    static let shopNames = ["REGAL CINEMA", "IRANI CAFE", "BOMBAY STORE", "SHREE KRIPA"]

    private static var cache: [String: UIImage] = [:]

    static func shopTexture(named name: String, fill: UIColor) -> UIImage {
        let key = "\(name)-\(fill.hash)"
        if let cached = cache[key] {
            return cached
        }
        let size = CGSize(width: 512, height: 160)
        let image = UIGraphicsImageRenderer(size: size).image { context in
            let rect = CGRect(origin: .zero, size: size)
            fill.setFill()
            context.fill(rect)
            UIColor(white: 0.08, alpha: 0.82).setFill()
            context.fill(rect.insetBy(dx: 10, dy: 18))
            UIColor(hex: 0xFFB82E).setStroke()
            let border = UIBezierPath(rect: rect.insetBy(dx: 16, dy: 24))
            border.lineWidth = 6
            border.stroke()

            let paragraph = NSMutableParagraphStyle()
            paragraph.alignment = .center
            let attrs: [NSAttributedString.Key: Any] = [
                .font: UIFont.systemFont(ofSize: name.count > 12 ? 42 : 50, weight: .black),
                .foregroundColor: UIColor(hex: 0xFFF4D8),
                .paragraphStyle: paragraph
            ]
            let textRect = CGRect(x: 20, y: 48, width: size.width - 40, height: 70)
            (name as NSString).draw(in: textRect, withAttributes: attrs)
        }
        cache[key] = image
        return image
    }

    static func taxiPlateImage() -> UIImage {
        if let cached = cache["mh01-plate"] {
            return cached
        }
        let size = CGSize(width: 256, height: 96)
        let image = UIGraphicsImageRenderer(size: size).image { context in
            UIColor(hex: 0xF5C518).setFill()
            context.fill(CGRect(origin: .zero, size: size))
            UIColor.black.setStroke()
            let border = UIBezierPath(rect: CGRect(x: 6, y: 6, width: size.width - 12, height: size.height - 12))
            border.lineWidth = 6
            border.stroke()
            let paragraph = NSMutableParagraphStyle()
            paragraph.alignment = .center
            let attrs: [NSAttributedString.Key: Any] = [
                .font: UIFont.monospacedSystemFont(ofSize: 42, weight: .black),
                .foregroundColor: UIColor.black,
                .paragraphStyle: paragraph
            ]
            ("MH01" as NSString).draw(in: CGRect(x: 8, y: 24, width: size.width - 16, height: 50), withAttributes: attrs)
        }
        cache["mh01-plate"] = image
        return image
    }

    static func skyGradientImage() -> UIImage {
        if let cached = cache["sky"] {
            return cached
        }
        let size = CGSize(width: 16, height: 512)
        let image = UIGraphicsImageRenderer(size: size).image { context in
            let colors = [
                UIColor(hex: 0x3D9BE0).cgColor,
                UIColor(hex: 0x6EC4F5).cgColor,
                UIColor(hex: 0xF3D48A).cgColor
            ]
            let gradient = CGGradient(
                colorsSpace: CGColorSpaceCreateDeviceRGB(),
                colors: colors as CFArray,
                locations: [0, 0.62, 1]
            )!
            context.cgContext.drawLinearGradient(
                gradient,
                start: CGPoint(x: 0, y: 0),
                end: CGPoint(x: 0, y: size.height),
                options: []
            )
        }
        cache["sky"] = image
        return image
    }

    static func makeCloud(scale: Float) -> SCNNode {
        let root = SCNNode()
        let blobs: [(Float, Float, Float, Float)] = [
            (0, 0, 0, 1.15),
            (0.9, 0.12, 0.1, 0.85),
            (-0.85, 0.08, -0.05, 0.78),
            (0.2, 0.38, 0.05, 0.7),
            (-0.25, 0.28, 0.18, 0.62)
        ]
        for blob in blobs {
            let sphere = SCNSphere(radius: CGFloat(blob.3))
            sphere.segmentCount = 6
            let node = SCNNode(geometry: sphere)
            let material = SCNMaterial()
            material.diffuse.contents = MumbaiPalette.cloud
            material.locksAmbientWithDiffuse = true
            material.lightingModel = .lambert
            node.geometry?.firstMaterial = material
            node.position = SCNVector3(blob.0, blob.1, blob.2)
            root.addChildNode(node)
        }
        root.scale = SCNVector3(scale, scale * 0.72, scale)
        return root
    }
}

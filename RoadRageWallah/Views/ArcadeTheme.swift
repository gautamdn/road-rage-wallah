import SwiftUI
import UIKit

enum ArcadeTheme {
    static let twilight = Color(hex: 0x191645)
    static let duskPlum = Color(hex: 0x492E69)
    static let sunsetCoral = Color(hex: 0xB84B47)
    static let marigold = Color(hex: 0xF59E2D)
    static let wallahGold = Color(hex: 0xFFB82E)
    static let cream = Color(hex: 0xFFF4D8)
    static let creamGold = Color(hex: 0xFFE7A8)
    static let navyGlass = Color(hex: 0x12183A)
    static let slateIndigo = Color(hex: 0x2A3158)
    static let playGreen = Color(hex: 0x2FCB6A)
    static let playGreenDeep = Color(hex: 0x1E9A4C)
    static let danger = Color(hex: 0xE23B3B)
    static let caution = Color(hex: 0xF0B429)
    static let safe = Color(hex: 0x3DDC84)
    static let ink = Color(hex: 0x1A1630)
    static let frost = Color.white.opacity(0.16)

    static let homeGradient = LinearGradient(
        colors: [twilight, duskPlum, sunsetCoral, marigold],
        startPoint: .top,
        endPoint: .bottom
    )

    static func rankAccent(for title: String) -> Color {
        switch title {
        case "Churchgate Legend":
            return wallahGold
        case "Lower Parel Pro":
            return Color(hex: 0xFF8A3D)
        case "Bandra Hustler":
            return Color(hex: 0x7ED0FF)
        default:
            return Color(hex: 0xD7C4FF)
        }
    }
}

extension Color {
    init(hex: UInt32, alpha: Double = 1) {
        self.init(
            .sRGB,
            red: Double((hex >> 16) & 0xFF) / 255.0,
            green: Double((hex >> 8) & 0xFF) / 255.0,
            blue: Double(hex & 0xFF) / 255.0,
            opacity: alpha
        )
    }
}

extension UIColor {
    convenience init(hex: UInt32, alpha: CGFloat = 1) {
        self.init(
            red: CGFloat((hex >> 16) & 0xFF) / 255.0,
            green: CGFloat((hex >> 8) & 0xFF) / 255.0,
            blue: CGFloat(hex & 0xFF) / 255.0,
            alpha: alpha
        )
    }
}

enum ScoreFormat {
    static func grouped(_ value: Int) -> String {
        let formatter = NumberFormatter()
        formatter.numberStyle = .decimal
        formatter.groupingSeparator = ","
        return formatter.string(from: NSNumber(value: value)) ?? "\(value)"
    }
}

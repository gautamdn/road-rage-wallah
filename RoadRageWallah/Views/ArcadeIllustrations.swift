import SwiftUI

struct MumbaiSkylineSilhouette: View {
    var body: some View {
        GeometryReader { proxy in
            let w = proxy.size.width
            let h = proxy.size.height
            ZStack(alignment: .bottom) {
                skylineLayer(
                    width: w,
                    height: h * 0.72,
                    color: Color(hex: 0x120E33).opacity(0.55),
                    peaks: [0.42, 0.58, 0.36, 0.70, 0.48, 0.62, 0.40, 0.66, 0.44, 0.54]
                )
                skylineLayer(
                    width: w,
                    height: h,
                    color: Color(hex: 0x0C0924).opacity(0.92),
                    peaks: [0.28, 0.46, 0.34, 0.78, 0.40, 0.58, 0.32, 0.70, 0.38, 0.50, 0.30]
                )
            }
        }
        .allowsHitTesting(false)
    }

    private func skylineLayer(width: CGFloat, height: CGFloat, color: Color, peaks: [CGFloat]) -> some View {
        Path { path in
            path.move(to: CGPoint(x: 0, y: height))
            let step = width / CGFloat(peaks.count)
            for (index, peak) in peaks.enumerated() {
                let x = CGFloat(index) * step
                let buildingHeight = height * peak
                path.addLine(to: CGPoint(x: x, y: height - buildingHeight * 0.72))
                path.addLine(to: CGPoint(x: x + step * 0.18, y: height - buildingHeight))
                path.addLine(to: CGPoint(x: x + step * 0.52, y: height - buildingHeight * 0.86))
                path.addLine(to: CGPoint(x: x + step * 0.78, y: height - buildingHeight * 0.64))
                path.addLine(to: CGPoint(x: x + step, y: height - buildingHeight * 0.70))
            }
            path.addLine(to: CGPoint(x: width, y: height))
            path.closeSubpath()
        }
        .fill(color)
    }
}

struct TiffinBicycleIllustration: View {
    var body: some View {
        ZStack {
            bicycle
            tiffinStack
                .offset(x: 18, y: -18)
        }
        .frame(width: 86, height: 78)
    }

    private var bicycle: some View {
        ZStack {
            wheel.offset(x: -22, y: 18)
            wheel.offset(x: 22, y: 18)
            Path { path in
                path.move(to: CGPoint(x: 20, y: 52))
                path.addLine(to: CGPoint(x: 40, y: 34))
                path.addLine(to: CGPoint(x: 62, y: 52))
                path.addLine(to: CGPoint(x: 48, y: 52))
                path.addLine(to: CGPoint(x: 36, y: 40))
            }
            .stroke(Color(hex: 0x1A1C22), style: StrokeStyle(lineWidth: 3.2, lineCap: .round, lineJoin: .round))
            Capsule()
                .fill(Color(hex: 0x2A2C34))
                .frame(width: 16, height: 5)
                .offset(x: -4, y: -2)
            Capsule()
                .fill(Color(hex: 0xC9CED6))
                .frame(width: 18, height: 3)
                .offset(x: 16, y: -8)
        }
    }

    private var wheel: some View {
        ZStack {
            Circle().stroke(Color(hex: 0x111318), lineWidth: 4).frame(width: 22, height: 22)
            Circle().fill(Color(hex: 0xC5CCD6)).frame(width: 6, height: 6)
        }
    }

    private var tiffinStack: some View {
        VStack(spacing: 1.5) {
            Capsule()
                .fill(Color(hex: 0xEEF2F6))
                .frame(width: 10, height: 4)
            ForEach(0..<4, id: \.self) { index in
                ZStack {
                    RoundedRectangle(cornerRadius: 3, style: .continuous)
                        .fill(
                            LinearGradient(
                                colors: [Color(hex: 0xF4F7FA), Color(hex: 0x9AA3B0), Color(hex: 0xD5DCE4)],
                                startPoint: .topLeading,
                                endPoint: .bottomTrailing
                            )
                        )
                    RoundedRectangle(cornerRadius: 3, style: .continuous)
                        .stroke(Color(hex: 0x5C6570), lineWidth: 0.8)
                    Rectangle()
                        .fill(Color(hex: 0x4A5360).opacity(0.55))
                        .frame(height: 1.2)
                        .offset(y: 5)
                }
                .frame(width: 28 - CGFloat(index) * 0.4, height: 11)
            }
        }
        .shadow(color: Color.black.opacity(0.18), radius: 2, y: 1)
    }
}

struct ATCTowerPlaneIllustration: View {
    var body: some View {
        ZStack {
            tower
            plane.offset(x: 16, y: -16)
        }
        .frame(width: 78, height: 74)
    }

    private var tower: some View {
        ZStack(alignment: .bottom) {
            RoundedRectangle(cornerRadius: 3, style: .continuous)
                .fill(Color(hex: 0x8EA0C8))
                .frame(width: 16, height: 42)
            RoundedRectangle(cornerRadius: 4, style: .continuous)
                .fill(Color(hex: 0xD7E4FF))
                .frame(width: 28, height: 16)
                .offset(y: -36)
            Capsule()
                .fill(Color(hex: 0xF2F6FF))
                .frame(width: 3, height: 12)
                .offset(y: -50)
        }
        .offset(x: -14, y: 8)
    }

    private var plane: some View {
        ZStack {
            Capsule()
                .fill(Color.white)
                .frame(width: 34, height: 8)
            Capsule()
                .fill(Color(hex: 0xB9C7EA))
                .frame(width: 16, height: 5)
                .rotationEffect(.degrees(-28))
                .offset(x: -2, y: -6)
            Capsule()
                .fill(Color(hex: 0xFFB82E))
                .frame(width: 8, height: 4)
                .offset(x: 14)
        }
        .rotationEffect(.degrees(-18))
    }
}

struct ScooterIllustration: View {
    var body: some View {
        ZStack {
            wheel.offset(x: -18, y: 16)
            wheel.offset(x: 18, y: 16)
            Capsule()
                .fill(Color(hex: 0xF25B4A))
                .frame(width: 36, height: 12)
                .offset(y: 6)
            RoundedRectangle(cornerRadius: 4, style: .continuous)
                .fill(Color(hex: 0xFFD36A))
                .frame(width: 16, height: 14)
                .offset(x: -2, y: -6)
            Capsule()
                .fill(Color(hex: 0x2A2E3A))
                .frame(width: 18, height: 3)
                .offset(x: 14, y: -8)
            Circle()
                .fill(Color(hex: 0xFFF4D8))
                .frame(width: 8, height: 8)
                .offset(x: 16, y: 2)
        }
        .frame(width: 78, height: 74)
    }

    private var wheel: some View {
        ZStack {
            Circle().stroke(Color(hex: 0x1A1C22), lineWidth: 3.5).frame(width: 18, height: 18)
            Circle().fill(Color(hex: 0xC5CCD6)).frame(width: 5, height: 5)
        }
    }
}

struct CuttingChaiGlassIllustration: View {
    var fill: Double
    var glowing: Bool

    var body: some View {
        ZStack {
            if glowing {
                Circle()
                    .fill(ArcadeTheme.wallahGold.opacity(0.28))
                    .frame(width: 62, height: 62)
                    .blur(radius: 6)
            }
            glass
            teaFill
            steam
        }
        .frame(width: 54, height: 58)
    }

    private var glass: some View {
        Path { path in
            path.move(to: CGPoint(x: 14, y: 8))
            path.addLine(to: CGPoint(x: 18, y: 50))
            path.addLine(to: CGPoint(x: 36, y: 50))
            path.addLine(to: CGPoint(x: 40, y: 8))
            path.closeSubpath()
        }
        .fill(Color.white.opacity(0.22))
        .overlay(
            Path { path in
                path.move(to: CGPoint(x: 14, y: 8))
                path.addLine(to: CGPoint(x: 18, y: 50))
                path.addLine(to: CGPoint(x: 36, y: 50))
                path.addLine(to: CGPoint(x: 40, y: 8))
            }
            .stroke(Color.white.opacity(0.9), lineWidth: 2)
        )
        .overlay(
            Path { path in
                path.move(to: CGPoint(x: 40, y: 16))
                path.addQuadCurve(to: CGPoint(x: 40, y: 34), control: CGPoint(x: 52, y: 25))
            }
            .stroke(Color.white.opacity(0.85), lineWidth: 2)
        )
    }

    private var teaFill: some View {
        let clamped = max(0.08, min(fill, 1))
        return Path { path in
            path.move(to: CGPoint(x: 17, y: 48))
            path.addLine(to: CGPoint(x: 19, y: 48 - CGFloat(clamped) * 32))
            path.addLine(to: CGPoint(x: 35, y: 48 - CGFloat(clamped) * 32))
            path.addLine(to: CGPoint(x: 37, y: 48))
            path.closeSubpath()
        }
        .fill(
            LinearGradient(
                colors: [Color(hex: 0xF6C15A), Color(hex: 0xC46A22)],
                startPoint: .top,
                endPoint: .bottom
            )
        )
    }

    private var steam: some View {
        HStack(spacing: 4) {
            Capsule().fill(Color.white.opacity(glowing ? 0.85 : 0.35)).frame(width: 2, height: 10)
            Capsule().fill(Color.white.opacity(glowing ? 0.7 : 0.28)).frame(width: 2, height: 13)
            Capsule().fill(Color.white.opacity(glowing ? 0.8 : 0.32)).frame(width: 2, height: 9)
        }
        .offset(y: -24)
    }
}

struct MumbaiRankBadge: View {
    let title: String

    var body: some View {
        VStack(spacing: 8) {
            ZStack {
                Circle()
                    .fill(
                        LinearGradient(
                            colors: [ArcadeTheme.rankAccent(for: title), ArcadeTheme.wallahGold],
                            startPoint: .top,
                            endPoint: .bottom
                        )
                    )
                    .frame(width: 86, height: 86)
                    .shadow(color: ArcadeTheme.wallahGold.opacity(0.45), radius: 12, y: 4)
                Circle()
                    .stroke(Color.white.opacity(0.7), lineWidth: 3)
                    .frame(width: 74, height: 74)
                Image(systemName: "seal.fill")
                    .font(.system(size: 30, weight: .bold))
                    .foregroundColor(ArcadeTheme.twilight)
            }
            Text(title.uppercased())
                .font(.system(size: 13, weight: .black, design: .rounded))
                .tracking(1.4)
                .foregroundColor(ArcadeTheme.wallahGold)
        }
    }
}

struct BurstAccent: View {
    var body: some View {
        HStack(spacing: 3) {
            Capsule().fill(ArcadeTheme.wallahGold).frame(width: 10, height: 3)
            Capsule().fill(ArcadeTheme.marigold).frame(width: 6, height: 3)
            Circle().fill(Color.white.opacity(0.9)).frame(width: 4, height: 4)
        }
    }
}

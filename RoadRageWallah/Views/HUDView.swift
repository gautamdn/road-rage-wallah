import SwiftUI

struct HUDView: View {
    @EnvironmentObject private var gameState: GameState
    @State private var comboPop = false

    var body: some View {
        VStack(spacing: 0) {
            topRow
            if gameState.isOpenRide {
                neighborhoodBanner
                    .padding(.top, 8)
            }
            Spacer()
                .allowsHitTesting(false)
            if gameState.isOpenRide {
                neighborhoodControls
                    .padding(.bottom, 8)
            }
            bottomRow
        }
        .padding(.horizontal, 14)
        .padding(.top, 10)
        .padding(.bottom, 16)
        .onChange(of: gameState.combo) { _ in
            comboPop = true
            DispatchQueue.main.asyncAfter(deadline: .now() + 0.18) {
                comboPop = false
            }
        }
    }

    private var topRow: some View {
        HStack(alignment: .top, spacing: 8) {
            scoreCapsule
            Spacer(minLength: 4)
            balanceCluster
                .allowsHitTesting(false)
            Spacer(minLength: 4)
            comboAndPause
        }
    }

    private var scoreCapsule: some View {
        VStack(alignment: .leading, spacing: 6) {
            HStack(spacing: 6) {
                Image(systemName: "star.fill")
                    .font(.system(size: 13, weight: .bold))
                    .foregroundColor(ArcadeTheme.wallahGold)
                Text(ScoreFormat.grouped(gameState.score))
                    .font(.system(size: 18, weight: .black, design: .rounded))
                    .foregroundColor(.white)
            }
            HStack(spacing: 6) {
                Image(systemName: "mappin.circle.fill")
                    .font(.system(size: 13, weight: .bold))
                    .foregroundColor(Color(hex: 0x7ED0FF))
                Text("\(gameState.distanceMeters)m")
                    .font(.system(size: 14, weight: .bold, design: .rounded))
                    .foregroundColor(.white.opacity(0.92))
            }
        }
        .padding(.horizontal, 12)
        .padding(.vertical, 10)
        .background(hudCapsule)
    }

    private var balanceCluster: some View {
        VStack(spacing: 6) {
            Text("DABBA BALANCE")
                .font(.system(size: 10, weight: .black, design: .rounded))
                .tracking(1.1)
                .foregroundColor(.white)
                .shadow(color: Color.black.opacity(0.35), radius: 2, y: 1)
            DabbaBalanceGauge(signedTilt: gameState.balanceSigned)
                .frame(width: 148, height: 28)
            Text("\(gameState.tiffinsRemaining) dabbas")
                .font(.system(size: 10, weight: .bold, design: .rounded))
                .foregroundColor(.white.opacity(0.85))
        }
        .padding(.top, 2)
    }

    private var comboAndPause: some View {
        HStack(spacing: 8) {
            Text("x\(gameState.combo)")
                .font(.system(size: 22, weight: .black, design: .rounded))
                .foregroundColor(ArcadeTheme.wallahGold)
                .scaleEffect(comboPop ? 1.22 : 1)
                .animation(.spring(response: 0.22, dampingFraction: 0.55), value: comboPop)
                .padding(.horizontal, 12)
                .padding(.vertical, 8)
                .background(hudCapsule)
            Button {
                gameState.pauseRun()
            } label: {
                Text("||")
                    .font(.system(size: 16, weight: .black, design: .rounded))
                    .foregroundColor(.white)
                    .frame(width: 40, height: 40)
                    .background(hudCapsule)
            }
        }
    }

    private var bottomRow: some View {
        HStack(alignment: .bottom) {
            powerUpStack
                .allowsHitTesting(false)
            Spacer()
            chaiBoostButton
        }
    }

    private var powerUpStack: some View {
        VStack(alignment: .leading, spacing: 6) {
            if gameState.dabbaLockRemaining > 0 {
                timerChip(label: "DABBA LOCK", remaining: gameState.dabbaLockRemaining, color: Color(hex: 0x3BB8C4))
            }
            if gameState.lunchRushRemaining > 0 {
                timerChip(label: "LUNCH RUSH 2X", remaining: gameState.lunchRushRemaining, color: Color(hex: 0xE24B62))
            }
            if gameState.chaiBoostActive {
                timerChip(label: "CUTTING CHAI", remaining: gameState.chaiBoostRemaining, color: Color(hex: 0xD4842A))
            }
        }
    }

    private var neighborhoodBanner: some View {
        HStack(spacing: 10) {
            Image(systemName: "location.north.fill")
                .font(.system(size: 16, weight: .black))
                .foregroundColor(ArcadeTheme.wallahGold)
                .rotationEffect(.radians(gameState.destinationBearing))
            VStack(alignment: .leading, spacing: 2) {
                Text(gameState.objectiveTitle.isEmpty ? "RIDE THE GRID" : gameState.objectiveTitle)
                    .font(.system(size: 12, weight: .black, design: .rounded))
                    .foregroundColor(.white)
                Text("\(gameState.destinationMeters)m  •  \(gameState.deliveriesCompleted)/\(max(gameState.deliveriesTotal, 4)) drops")
                    .font(.system(size: 11, weight: .bold, design: .rounded))
                    .foregroundColor(.white.opacity(0.82))
            }
            Spacer(minLength: 0)
            if gameState.trafficLightRed {
                Text("RED LIGHT")
                    .font(.system(size: 10, weight: .black, design: .rounded))
                    .foregroundColor(.white)
                    .padding(.horizontal, 8)
                    .padding(.vertical, 5)
                    .background(Capsule().fill(ArcadeTheme.danger.opacity(0.92)))
            }
        }
        .padding(.horizontal, 12)
        .padding(.vertical, 8)
        .background(hudCapsule)
        .allowsHitTesting(false)
    }

    private var neighborhoodControls: some View {
        HStack(alignment: .bottom) {
            HStack(spacing: 10) {
                steerButton(title: "◀", axis: -1)
                steerButton(title: "▶", axis: 1)
            }
            Spacer()
            Button {
                gameState.requestHorn()
            } label: {
                VStack(spacing: 4) {
                    Text("HORN")
                        .font(.system(size: 12, weight: .black, design: .rounded))
                    Text("OK")
                        .font(.system(size: 10, weight: .bold, design: .rounded))
                }
                .foregroundColor(.white)
                .frame(width: 64, height: 64)
                .background(
                    Circle()
                        .fill(ArcadeTheme.navyGlass.opacity(0.78))
                        .overlay(Circle().stroke(ArcadeTheme.wallahGold.opacity(gameState.hornReady ? 0.9 : 0.3), lineWidth: 3))
                )
            }
            .disabled(!gameState.hornReady)
        }
    }

    private func steerButton(title: String, axis: Float) -> some View {
        Text(title)
            .font(.system(size: 22, weight: .black, design: .rounded))
            .foregroundColor(.white)
            .frame(width: 62, height: 62)
            .background(
                Circle()
                    .fill(ArcadeTheme.navyGlass.opacity(0.78))
                    .overlay(Circle().stroke(Color.white.opacity(0.18), lineWidth: 1))
            )
            .gesture(
                DragGesture(minimumDistance: 0)
                    .onChanged { _ in
                        gameState.steerHold = axis
                    }
                    .onEnded { _ in
                        if gameState.steerHold == axis {
                            gameState.steerHold = 0
                        }
                    }
            )
    }

    private var chaiBoostButton: some View {
        let ready = gameState.chaiBoostCharge >= 1 || gameState.chaiBoostActive
        return Button {
            gameState.requestBoost()
        } label: {
            VStack(spacing: 6) {
                ZStack {
                    Circle()
                        .fill(ArcadeTheme.navyGlass.opacity(0.72))
                        .frame(width: 78, height: 78)
                    Circle()
                        .stroke(
                            LinearGradient(
                                colors: [ArcadeTheme.wallahGold, ArcadeTheme.marigold],
                                startPoint: .top,
                                endPoint: .bottom
                            ),
                            lineWidth: 4
                        )
                        .frame(width: 78, height: 78)
                        .shadow(color: ready ? ArcadeTheme.wallahGold.opacity(0.7) : Color.clear, radius: ready ? 10 : 0)
                    CuttingChaiGlassIllustration(
                        fill: gameState.chaiBoostActive ? 1 : max(gameState.chaiBoostCharge, 0.18),
                        glowing: ready
                    )
                    .scaleEffect(ready ? 1.04 : 1)
                    .animation(
                        ready
                            ? .easeInOut(duration: 0.7).repeatForever(autoreverses: true)
                            : .default,
                        value: ready
                    )
                }
                Text("CHAI BOOST")
                    .font(.system(size: 10, weight: .black, design: .rounded))
                    .tracking(0.7)
                    .foregroundColor(.white)
                    .padding(.horizontal, 10)
                    .padding(.vertical, 5)
                    .background(Capsule().fill(ArcadeTheme.navyGlass.opacity(0.82)))
            }
        }
        .disabled(gameState.chaiBoostCharge < 1 || gameState.phase != .playing || gameState.chaiBoostActive)
        .opacity(gameState.chaiBoostCharge >= 1 || gameState.chaiBoostActive ? 1 : 0.72)
    }

    private var hudCapsule: some View {
        Capsule()
            .fill(ArcadeTheme.navyGlass.opacity(0.72))
            .overlay(Capsule().stroke(Color.white.opacity(0.12), lineWidth: 1))
    }

    private func timerChip(label: String, remaining: Double, color: Color) -> some View {
        Text("\(label) \(String(format: "%.1f", remaining))s")
            .font(.system(.caption2, design: .rounded).weight(.black))
            .foregroundColor(.white)
            .padding(.horizontal, 10)
            .padding(.vertical, 6)
            .background(Capsule().fill(color.opacity(0.92)))
    }
}

struct DabbaBalanceGauge: View {
    var signedTilt: Double

    var body: some View {
        GeometryReader { proxy in
            let width = proxy.size.width
            let clamped = max(-1, min(signedTilt, 1))
            let indicatorX = (CGFloat(clamped) + 1) * 0.5 * width
            ZStack {
                Capsule()
                    .fill(Color.black.opacity(0.28))
                HStack(spacing: 2) {
                    segment(ArcadeTheme.danger)
                    segment(ArcadeTheme.caution)
                    segment(ArcadeTheme.safe)
                    segment(ArcadeTheme.caution)
                    segment(ArcadeTheme.danger)
                }
                .padding(3)
                TrianglePointer()
                    .fill(Color.white)
                    .frame(width: 10, height: 7)
                    .offset(y: -16)
                Circle()
                    .fill(ArcadeTheme.wallahGold)
                    .frame(width: 16, height: 16)
                    .shadow(color: ArcadeTheme.wallahGold.opacity(0.9), radius: 6)
                    .overlay(Circle().stroke(Color.white, lineWidth: 1.5))
                    .position(x: min(max(indicatorX, 10), width - 10), y: proxy.size.height / 2)
            }
        }
    }

    private func segment(_ color: Color) -> some View {
        Capsule().fill(color)
    }
}

private struct TrianglePointer: Shape {
    func path(in rect: CGRect) -> Path {
        var path = Path()
        path.move(to: CGPoint(x: rect.midX, y: rect.maxY))
        path.addLine(to: CGPoint(x: rect.minX, y: rect.minY))
        path.addLine(to: CGPoint(x: rect.maxX, y: rect.minY))
        path.closeSubpath()
        return path
    }
}

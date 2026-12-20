import SwiftUI

struct HUDView: View {
    @EnvironmentObject private var gameState: GameState

    var body: some View {
        VStack(spacing: 10) {
            topBar
            wobbleGauge
                .allowsHitTesting(false)
            Spacer()
                .allowsHitTesting(false)
            powerUpRow
                .allowsHitTesting(false)
            chaiBar
            Text("Swipe lanes · Up jump · Down steady · Tap chai")
                .font(.system(.caption2, design: .rounded).weight(.semibold))
                .foregroundColor(.white.opacity(0.9))
                .padding(.bottom, 10)
        }
        .padding(.horizontal, 16)
        .padding(.top, 12)
    }

    private var topBar: some View {
        HStack(alignment: .top) {
            VStack(alignment: .leading, spacing: 4) {
                hudChip(title: "SCORE", value: "\(gameState.score)")
                hudChip(title: "TIFFINS", value: "\(gameState.tiffinsRemaining)")
            }
            Spacer()
            VStack(spacing: 4) {
                Text("COMBO x\(gameState.combo)")
                    .font(.system(.headline, design: .rounded).weight(.black))
                    .foregroundColor(.white)
                    .padding(.horizontal, 12)
                    .padding(.vertical, 6)
                    .background(Capsule().fill(Color(red: 0.92, green: 0.32, blue: 0.42)))
                Text(gameState.rankTitle)
                    .font(.system(.caption, design: .rounded).weight(.bold))
                    .foregroundColor(.white)
            }
            Spacer()
            VStack(alignment: .trailing, spacing: 4) {
                hudChip(title: "DIST", value: "\(gameState.distanceMeters)m")
                Button {
                    gameState.pauseRun()
                } label: {
                    Text("PAUSE")
                        .font(.system(.caption, design: .rounded).weight(.black))
                        .foregroundColor(.white)
                        .padding(.horizontal, 12)
                        .padding(.vertical, 8)
                        .background(Capsule().fill(Color.black.opacity(0.35)))
                }
            }
        }
    }

    private var wobbleGauge: some View {
        VStack(alignment: .leading, spacing: 6) {
            HStack {
                Text("TIFFIN BALANCE")
                    .font(.system(.caption2, design: .rounded).weight(.black))
                    .foregroundColor(.white)
                Spacer()
                Text(gameState.wobbleNormalized > 0.72 ? "STEADY NOW" : "STACKED")
                    .font(.system(.caption2, design: .rounded).weight(.bold))
                    .foregroundColor(.white.opacity(0.9))
            }
            GeometryReader { proxy in
                ZStack(alignment: .leading) {
                    Capsule().fill(Color.white.opacity(0.25))
                    Capsule()
                        .fill(wobbleColor)
                        .frame(width: max(12, proxy.size.width * gameState.wobbleNormalized))
                    Circle()
                        .fill(Color.white)
                        .frame(width: 16, height: 16)
                        .offset(x: max(0, proxy.size.width * gameState.wobbleNormalized - 8))
                }
            }
            .frame(height: 16)
        }
        .padding(10)
        .background(
            RoundedRectangle(cornerRadius: 14, style: .continuous)
                .fill(Color.black.opacity(0.28))
        )
    }

    private var wobbleColor: Color {
        if gameState.wobbleNormalized > 0.75 {
            return Color(red: 0.92, green: 0.28, blue: 0.28)
        }
        if gameState.wobbleNormalized > 0.45 {
            return Color(red: 0.98, green: 0.72, blue: 0.18)
        }
        return Color(red: 0.28, green: 0.78, blue: 0.48)
    }

    private var powerUpRow: some View {
        HStack(spacing: 8) {
            if gameState.dabbaLockRemaining > 0 {
                timerChip(label: "DABBA LOCK", remaining: gameState.dabbaLockRemaining, color: Color(red: 0.28, green: 0.70, blue: 0.76))
            }
            if gameState.lunchRushRemaining > 0 {
                timerChip(label: "LUNCH RUSH 2X", remaining: gameState.lunchRushRemaining, color: Color(red: 0.92, green: 0.32, blue: 0.42))
            }
            if gameState.chaiBoostActive {
                timerChip(label: "CUTTING CHAI", remaining: gameState.chaiBoostRemaining, color: Color(red: 0.78, green: 0.42, blue: 0.18))
            }
            Spacer()
        }
    }

    private var chaiBar: some View {
        HStack(spacing: 10) {
            VStack(alignment: .leading, spacing: 4) {
                Text("CUTTING CHAI")
                    .font(.system(.caption2, design: .rounded).weight(.black))
                    .foregroundColor(.white)
                GeometryReader { proxy in
                    ZStack(alignment: .leading) {
                        Capsule().fill(Color.white.opacity(0.22))
                        Capsule()
                            .fill(Color(red: 0.86, green: 0.48, blue: 0.18))
                            .frame(width: proxy.size.width * gameState.chaiBoostCharge)
                    }
                }
                .frame(height: 12)
            }
            Button {
                gameState.requestBoost()
            } label: {
                Text(gameState.chaiBoostCharge >= 1 ? "BOOST" : "WAIT")
                    .font(.system(.caption, design: .rounded).weight(.black))
                    .foregroundColor(.white)
                    .padding(.horizontal, 14)
                    .padding(.vertical, 10)
                    .background(
                        Capsule().fill(
                            gameState.chaiBoostCharge >= 1
                            ? Color(red: 0.86, green: 0.42, blue: 0.14)
                            : Color.gray.opacity(0.55)
                        )
                    )
            }
            .disabled(gameState.chaiBoostCharge < 1 || gameState.phase != .playing)
        }
        .padding(10)
        .background(
            RoundedRectangle(cornerRadius: 14, style: .continuous)
                .fill(Color.black.opacity(0.28))
        )
    }

    private func hudChip(title: String, value: String) -> some View {
        VStack(alignment: .leading, spacing: 1) {
            Text(title)
                .font(.system(.caption2, design: .rounded).weight(.bold))
                .foregroundColor(.white.opacity(0.8))
            Text(value)
                .font(.system(.title3, design: .rounded).weight(.black))
                .foregroundColor(.white)
        }
        .padding(.horizontal, 10)
        .padding(.vertical, 6)
        .background(
            RoundedRectangle(cornerRadius: 12, style: .continuous)
                .fill(Color.black.opacity(0.28))
        )
    }

    private func timerChip(label: String, remaining: Double, color: Color) -> some View {
        Text("\(label) \(String(format: "%.1f", remaining))s")
            .font(.system(.caption2, design: .rounded).weight(.black))
            .foregroundColor(.white)
            .padding(.horizontal, 10)
            .padding(.vertical, 6)
            .background(Capsule().fill(color))
    }
}

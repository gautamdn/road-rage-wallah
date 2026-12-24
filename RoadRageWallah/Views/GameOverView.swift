import SwiftUI

struct GameOverView: View {
    @EnvironmentObject private var gameState: GameState
    @State private var submitted = false

    var body: some View {
        VStack(spacing: 14) {
            Text("RUN OVER")
                .font(.system(size: 14, weight: .black, design: .rounded))
                .tracking(2.6)
                .foregroundColor(Color.white.opacity(0.86))
            MumbaiRankBadge(title: gameState.rankTitle)
            Text(gameState.crashReason)
                .font(.system(.body, design: .rounded).weight(.semibold))
                .foregroundColor(.white.opacity(0.9))
                .multilineTextAlignment(.center)
                .padding(.horizontal, 24)

            VStack(spacing: 10) {
                statRow("Score", ScoreFormat.grouped(gameState.lastRun?.score ?? gameState.score))
                statRow("Distance", "\(gameState.lastRun?.distanceMeters ?? gameState.distanceMeters) m")
                statRow("Tiffins left", "\(gameState.lastRun?.tiffinsRemaining ?? gameState.tiffinsRemaining)")
                statRow("Best combo", "x\(gameState.lastRun?.bestCombo ?? gameState.bestCombo)")
                if gameState.lastRun?.modeId == DabbawalaCircuitMode.modeId {
                    statRow("Deliveries", "\(gameState.deliveriesCompleted)/\(max(gameState.deliveriesTotal, 1))")
                }
            }
            .padding(16)
            .background(
                RoundedRectangle(cornerRadius: 20, style: .continuous)
                    .fill(ArcadeTheme.cream.opacity(0.94))
                    .overlay(
                        RoundedRectangle(cornerRadius: 20, style: .continuous)
                            .stroke(ArcadeTheme.wallahGold.opacity(0.7), lineWidth: 1.5)
                    )
            )
            .padding(.horizontal, 24)

            TextField("Rider name", text: $gameState.playerName)
                .textFieldStyle(.roundedBorder)
                .padding(.horizontal, 28)
                .disabled(submitted)

            Button(submitted ? "Saved to Board" : "Submit Score") {
                gameState.submitLastRun()
                submitted = true
            }
            .buttonStyle(ArcadeButtonStyle(fill: ArcadeTheme.playGreenDeep))
            .padding(.horizontal, 24)
            .disabled(submitted)

            Button("Ride Again") {
                submitted = false
                gameState.startRun(modeId: gameState.selectedModeId)
            }
            .buttonStyle(ArcadeButtonStyle(fill: ArcadeTheme.marigold))
            .padding(.horizontal, 24)

            HStack(spacing: 12) {
                Button("Leaderboard") {
                    gameState.showLeaderboard()
                }
                .buttonStyle(ArcadeButtonStyle(fill: ArcadeTheme.duskPlum))
                Button("Modes") {
                    gameState.showModeSelect()
                }
                .buttonStyle(ArcadeButtonStyle(fill: ArcadeTheme.navyGlass))
            }
            .padding(.horizontal, 24)
            Spacer()
        }
        .padding(.top, 28)
    }

    private func statRow(_ title: String, _ value: String) -> some View {
        HStack {
            Text(title)
                .font(.system(.body, design: .rounded).weight(.semibold))
            Spacer()
            Text(value)
                .font(.system(.title3, design: .rounded).weight(.black))
        }
        .foregroundColor(ArcadeTheme.ink)
    }
}

import SwiftUI

struct GameOverView: View {
    @EnvironmentObject private var gameState: GameState
    @State private var submitted = false

    var body: some View {
        VStack(spacing: 16) {
            Text("RUN OVER")
                .font(.system(size: 16, weight: .bold, design: .rounded))
                .tracking(3)
                .foregroundColor(Color(red: 0.22, green: 0.28, blue: 0.34))
            Text(gameState.rankTitle)
                .font(.system(size: 34, weight: .black, design: .rounded))
                .foregroundColor(Color(red: 0.90, green: 0.32, blue: 0.22))
                .multilineTextAlignment(.center)
            Text(gameState.crashReason)
                .font(.system(.body, design: .rounded))
                .foregroundColor(Color(red: 0.24, green: 0.30, blue: 0.36))
                .multilineTextAlignment(.center)
                .padding(.horizontal, 24)

            VStack(spacing: 10) {
                statRow("Score", "\(gameState.lastRun?.score ?? gameState.score)")
                statRow("Distance", "\(gameState.lastRun?.distanceMeters ?? gameState.distanceMeters) m")
                statRow("Tiffins left", "\(gameState.lastRun?.tiffinsRemaining ?? gameState.tiffinsRemaining)")
                statRow("Best combo", "x\(gameState.lastRun?.bestCombo ?? gameState.bestCombo)")
            }
            .padding(16)
            .background(
                RoundedRectangle(cornerRadius: 20, style: .continuous)
                    .fill(Color.white.opacity(0.9))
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
            .buttonStyle(ArcadeButtonStyle(fill: Color(red: 0.18, green: 0.58, blue: 0.52)))
            .padding(.horizontal, 24)
            .disabled(submitted)

            Button("Ride Again") {
                submitted = false
                gameState.startRun(modeId: gameState.selectedModeId)
            }
            .buttonStyle(ArcadeButtonStyle(fill: Color(red: 1.0, green: 0.55, blue: 0.16)))
            .padding(.horizontal, 24)

            HStack(spacing: 12) {
                Button("Leaderboard") {
                    gameState.showLeaderboard()
                }
                .buttonStyle(ArcadeButtonStyle(fill: Color(red: 0.22, green: 0.48, blue: 0.72)))
                Button("Modes") {
                    gameState.showModeSelect()
                }
                .buttonStyle(ArcadeButtonStyle(fill: Color(red: 0.38, green: 0.40, blue: 0.48)))
            }
            .padding(.horizontal, 24)
            Spacer()
        }
        .padding(.top, 36)
    }

    private func statRow(_ title: String, _ value: String) -> some View {
        HStack {
            Text(title)
                .font(.system(.body, design: .rounded).weight(.semibold))
            Spacer()
            Text(value)
                .font(.system(.title3, design: .rounded).weight(.black))
        }
        .foregroundColor(Color(red: 0.16, green: 0.20, blue: 0.26))
    }
}

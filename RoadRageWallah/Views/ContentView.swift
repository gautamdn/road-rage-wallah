import SwiftUI

struct ContentView: View {
    @EnvironmentObject private var gameState: GameState

    var body: some View {
        ZStack {
            MumbaiBackdrop()
            switch gameState.phase {
            case .modeSelect:
                ModeSelectView()
            case .playing, .paused:
                gameplay
            case .gameOver:
                GameOverView()
            case .leaderboard:
                LeaderboardView()
            }
        }
        .animation(.easeInOut(duration: 0.22), value: gameState.phase)
    }

    private var gameplay: some View {
        ZStack {
            SceneKitGameView()
                .ignoresSafeArea()
            HUDView()
                .allowsHitTesting(gameState.phase == .playing)
            if gameState.phase == .paused {
                pauseOverlay
            }
        }
    }

    private var pauseOverlay: some View {
        ZStack {
            Color.black.opacity(0.45).ignoresSafeArea()
            VStack(spacing: 16) {
                Text("Lunch Break")
                    .font(.system(size: 32, weight: .heavy, design: .rounded))
                    .foregroundColor(.white)
                Text("The dabbas are holding steady.")
                    .font(.system(.body, design: .rounded))
                    .foregroundColor(.white.opacity(0.85))
                Button("Keep Riding") {
                    gameState.resumeRun()
                }
                .buttonStyle(ArcadeButtonStyle(fill: Color(red: 1.0, green: 0.55, blue: 0.16)))
                Button("Back to Modes") {
                    gameState.showModeSelect()
                }
                .buttonStyle(ArcadeButtonStyle(fill: Color(red: 0.22, green: 0.55, blue: 0.72)))
            }
            .padding(28)
            .background(
                RoundedRectangle(cornerRadius: 24, style: .continuous)
                    .fill(Color(red: 0.12, green: 0.16, blue: 0.22).opacity(0.92))
            )
        }
    }
}

struct MumbaiBackdrop: View {
    var body: some View {
        LinearGradient(
            colors: [
                Color(red: 0.45, green: 0.78, blue: 0.96),
                Color(red: 1.00, green: 0.78, blue: 0.42),
                Color(red: 0.98, green: 0.55, blue: 0.38)
            ],
            startPoint: .top,
            endPoint: .bottom
        )
        .ignoresSafeArea()
    }
}

struct ArcadeButtonStyle: ButtonStyle {
    var fill: Color

    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .font(.system(.headline, design: .rounded).weight(.bold))
            .foregroundColor(.white)
            .padding(.horizontal, 22)
            .padding(.vertical, 12)
            .frame(maxWidth: .infinity)
            .background(
                RoundedRectangle(cornerRadius: 16, style: .continuous)
                    .fill(fill)
                    .shadow(color: fill.opacity(0.35), radius: configuration.isPressed ? 2 : 8, y: 4)
            )
            .scaleEffect(configuration.isPressed ? 0.97 : 1)
    }
}

struct ContentView_Previews: PreviewProvider {
    static var previews: some View {
        ContentView()
            .environmentObject(GameState())
    }
}

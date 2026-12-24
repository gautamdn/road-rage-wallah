import SwiftUI

struct ContentView: View {
    @EnvironmentObject private var gameState: GameState

    var body: some View {
        ZStack {
            if gameState.phase != .playing && gameState.phase != .paused {
                MumbaiBackdrop()
            }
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
            Color.black.opacity(0.5).ignoresSafeArea()
            VStack(spacing: 16) {
                Text("LUNCH BREAK")
                    .font(.system(size: 14, weight: .black, design: .rounded))
                    .tracking(2.4)
                    .foregroundColor(ArcadeTheme.wallahGold)
                Text("Dabbas Holding")
                    .font(.system(size: 30, weight: .heavy, design: .rounded))
                    .foregroundColor(.white)
                Text(gameState.isOpenRide
                     ? "Drag to steer, swipe down to steady the dabbas, and tap HORN to clear the street."
                     : "The tiffin stack is steady. Ride when you are ready.")
                    .font(.system(.body, design: .rounded))
                    .foregroundColor(.white.opacity(0.85))
                    .multilineTextAlignment(.center)
                Button("Keep Riding") {
                    gameState.resumeRun()
                }
                .buttonStyle(ArcadeButtonStyle(fill: ArcadeTheme.marigold))
                Button("Back to Modes") {
                    gameState.showModeSelect()
                }
                .buttonStyle(ArcadeButtonStyle(fill: ArcadeTheme.duskPlum))
            }
            .padding(28)
            .background(
                RoundedRectangle(cornerRadius: 24, style: .continuous)
                    .fill(ArcadeTheme.navyGlass.opacity(0.94))
                    .overlay(
                        RoundedRectangle(cornerRadius: 24, style: .continuous)
                            .stroke(ArcadeTheme.wallahGold.opacity(0.35), lineWidth: 1.5)
                    )
            )
            .padding(.horizontal, 28)
        }
    }
}

struct MumbaiBackdrop: View {
    var body: some View {
        ZStack(alignment: .bottom) {
            ArcadeTheme.homeGradient
            MumbaiSkylineSilhouette()
                .frame(height: 150)
        }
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

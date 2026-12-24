import SwiftUI

struct LeaderboardView: View {
    @EnvironmentObject private var gameState: GameState

    private var boardModeId: String {
        gameState.lastRun?.modeId ?? gameState.selectedModeId
    }

    private var boardTitle: String {
        boardModeId == DabbawalaCircuitMode.modeId ? "Dabbawala Circuit" : "Dabbawala Dash"
    }

    private var entries: [LeaderboardEntry] {
        gameState.localLeaderboard.topEntries(modeId: boardModeId, limit: 20)
    }

    var body: some View {
        VStack(spacing: 16) {
            Text("MUMBAI BOARD")
                .font(.system(size: 14, weight: .black, design: .rounded))
                .tracking(2.4)
                .foregroundColor(ArcadeTheme.wallahGold)
            Text(boardTitle)
                .font(.system(size: 32, weight: .black, design: .rounded))
                .foregroundColor(.white)
                .shadow(color: Color.black.opacity(0.3), radius: 0, y: 3)

            if entries.isEmpty {
                Text("No lunch runs yet. Keep the dabbas stacked and claim Churchgate.")
                    .font(.system(.body, design: .rounded).weight(.semibold))
                    .multilineTextAlignment(.center)
                    .foregroundColor(.white.opacity(0.9))
                    .padding(.horizontal, 28)
                    .padding(.top, 24)
            } else {
                ScrollView {
                    VStack(spacing: 10) {
                        ForEach(Array(entries.enumerated()), id: \.element.id) { index, entry in
                            HStack {
                                Text("#\(index + 1)")
                                    .font(.system(.headline, design: .rounded).weight(.black))
                                    .foregroundColor(ArcadeTheme.marigold)
                                    .frame(width: 42, alignment: .leading)
                                VStack(alignment: .leading, spacing: 2) {
                                    Text(entry.playerName)
                                        .font(.system(.headline, design: .rounded).weight(.bold))
                                    Text("\(entry.rankTitle) · \(entry.distanceMeters)m · \(entry.tiffinsRemaining) dabbas")
                                        .font(.system(.caption, design: .rounded))
                                        .foregroundColor(ArcadeTheme.ink.opacity(0.65))
                                }
                                Spacer()
                                Text(ScoreFormat.grouped(entry.score))
                                    .font(.system(.title3, design: .rounded).weight(.black))
                            }
                            .foregroundColor(ArcadeTheme.ink)
                            .padding(12)
                            .background(
                                RoundedRectangle(cornerRadius: 14, style: .continuous)
                                    .fill(ArcadeTheme.cream.opacity(0.94))
                            )
                        }
                    }
                    .padding(.horizontal, 20)
                }
            }

            Spacer()
            Button("Back") {
                gameState.showModeSelect()
            }
            .buttonStyle(ArcadeButtonStyle(fill: ArcadeTheme.duskPlum))
            .padding(.horizontal, 24)
            .padding(.bottom, 20)
        }
        .padding(.top, 32)
    }
}

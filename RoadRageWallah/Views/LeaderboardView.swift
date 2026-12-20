import SwiftUI

struct LeaderboardView: View {
    @EnvironmentObject private var gameState: GameState

    private var entries: [LeaderboardEntry] {
        gameState.localLeaderboard.topEntries(modeId: DabbawalaDashMode.modeId, limit: 20)
    }

    var body: some View {
        VStack(spacing: 16) {
            Text("MUMBAI BOARD")
                .font(.system(size: 16, weight: .bold, design: .rounded))
                .tracking(3)
                .foregroundColor(Color(red: 0.22, green: 0.28, blue: 0.34))
            Text("Dabbawala Dash")
                .font(.system(size: 32, weight: .black, design: .rounded))
                .foregroundColor(Color(red: 0.90, green: 0.32, blue: 0.22))

            if entries.isEmpty {
                Text("No lunch runs yet. Keep the dabbas stacked and claim Churchgate.")
                    .font(.system(.body, design: .rounded))
                    .multilineTextAlignment(.center)
                    .foregroundColor(Color(red: 0.24, green: 0.30, blue: 0.36))
                    .padding(.horizontal, 28)
                    .padding(.top, 24)
            } else {
                ScrollView {
                    VStack(spacing: 10) {
                        ForEach(Array(entries.enumerated()), id: \.element.id) { index, entry in
                            HStack {
                                Text("#\(index + 1)")
                                    .font(.system(.headline, design: .rounded).weight(.black))
                                    .frame(width: 42, alignment: .leading)
                                VStack(alignment: .leading, spacing: 2) {
                                    Text(entry.playerName)
                                        .font(.system(.headline, design: .rounded).weight(.bold))
                                    Text("\(entry.rankTitle) · \(entry.distanceMeters)m · \(entry.tiffinsRemaining) dabbas")
                                        .font(.system(.caption, design: .rounded))
                                        .foregroundColor(.secondary)
                                }
                                Spacer()
                                Text("\(entry.score)")
                                    .font(.system(.title3, design: .rounded).weight(.black))
                            }
                            .padding(12)
                            .background(
                                RoundedRectangle(cornerRadius: 14, style: .continuous)
                                    .fill(Color.white.opacity(0.9))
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
            .buttonStyle(ArcadeButtonStyle(fill: Color(red: 0.22, green: 0.48, blue: 0.72)))
            .padding(.horizontal, 24)
            .padding(.bottom, 20)
        }
        .padding(.top, 32)
    }
}

import SwiftUI

struct ModeSelectView: View {
    @EnvironmentObject private var gameState: GameState

    var body: some View {
        VStack(spacing: 18) {
            header
            ScrollView {
                VStack(spacing: 14) {
                    ForEach(Array(ModeCatalog.all.enumerated()), id: \.offset) { _, mode in
                        ModeCard(mode: mode) {
                            guard mode.isPlayable else { return }
                            gameState.startRun(modeId: mode.id)
                        }
                    }
                }
                .padding(.horizontal, 20)
                .padding(.bottom, 12)
            }
            Button("Leaderboard") {
                gameState.showLeaderboard()
            }
            .buttonStyle(ArcadeButtonStyle(fill: Color(red: 0.18, green: 0.52, blue: 0.62)))
            .padding(.horizontal, 20)
            .padding(.bottom, 18)
        }
    }

    private var header: some View {
        VStack(spacing: 6) {
            Text("ROAD RAGE")
                .font(.system(size: 18, weight: .bold, design: .rounded))
                .tracking(4)
                .foregroundColor(Color(red: 0.18, green: 0.28, blue: 0.38))
            Text("WALLAH")
                .font(.system(size: 42, weight: .black, design: .rounded))
                .foregroundColor(Color(red: 0.92, green: 0.32, blue: 0.22))
            Text("Bright streets. Tight lanes. Lunch on the line.")
                .font(.system(.subheadline, design: .rounded))
                .foregroundColor(Color(red: 0.22, green: 0.30, blue: 0.38))
        }
        .padding(.top, 28)
    }
}

private struct ModeCard: View {
    let mode: any GameMode
    let action: () -> Void

    var body: some View {
        Button(action: action) {
            HStack(alignment: .center, spacing: 14) {
                RoundedRectangle(cornerRadius: 14, style: .continuous)
                    .fill(mode.accent)
                    .frame(width: 58, height: 58)
                    .overlay(
                        Text(mode.stageLabel.replacingOccurrences(of: "Stage ", with: "S"))
                            .font(.system(.headline, design: .rounded).weight(.black))
                            .foregroundColor(.white)
                    )
                VStack(alignment: .leading, spacing: 4) {
                    Text(mode.title)
                        .font(.system(.title3, design: .rounded).weight(.heavy))
                        .foregroundColor(Color(red: 0.14, green: 0.18, blue: 0.24))
                    Text("\(mode.city) · \(mode.subtitle)")
                        .font(.system(.footnote, design: .rounded))
                        .foregroundColor(Color(red: 0.28, green: 0.34, blue: 0.40))
                        .multilineTextAlignment(.leading)
                }
                Spacer()
                Text(mode.isPlayable ? "RIDE" : "SOON")
                    .font(.system(.caption, design: .rounded).weight(.black))
                    .padding(.horizontal, 10)
                    .padding(.vertical, 6)
                    .background(
                        Capsule().fill(mode.isPlayable ? mode.accent : Color.gray.opacity(0.35))
                    )
                    .foregroundColor(.white)
            }
            .padding(14)
            .background(
                RoundedRectangle(cornerRadius: 20, style: .continuous)
                    .fill(Color.white.opacity(0.88))
                    .shadow(color: Color.black.opacity(0.08), radius: 10, y: 4)
            )
        }
        .disabled(!mode.isPlayable)
        .opacity(mode.isPlayable ? 1 : 0.78)
    }
}

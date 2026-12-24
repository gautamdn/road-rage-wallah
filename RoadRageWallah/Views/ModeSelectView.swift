import SwiftUI

struct ModeSelectView: View {
    @EnvironmentObject private var gameState: GameState

    var body: some View {
        ZStack(alignment: .bottom) {
            ArcadeTheme.homeGradient.ignoresSafeArea()
            VStack(spacing: 0) {
                MumbaiSkylineSilhouette()
                    .frame(height: 168)
                    .padding(.bottom, -8)
            }
            .frame(maxHeight: .infinity, alignment: .bottom)
            .ignoresSafeArea(edges: .bottom)

            VStack(spacing: 16) {
                titleStack
                    .padding(.top, 18)
                ScrollView(showsIndicators: false) {
                    VStack(spacing: 14) {
                        DabbawalaModeCard(
                            title: "Dabbawala Dash",
                            subtitle: "Mumbai • Balance the tiffin stack",
                            action: { gameState.startRun(modeId: DabbawalaDashMode.modeId) }
                        )
                        DabbawalaModeCard(
                            title: "Dabbawala Circuit",
                            subtitle: "Mumbai • Steer the open neighborhood",
                            action: { gameState.startRun(modeId: DabbawalaCircuitMode.modeId) }
                        )
                        ComingSoonModeCard(
                            title: ModeCatalog.airportSprint.title,
                            subtitle: "Bengaluru • Beat Silk Board to the gate",
                            illustration: AnyView(ATCTowerPlaneIllustration())
                        )
                        ComingSoonModeCard(
                            title: ModeCatalog.gullyRush.title,
                            subtitle: "Narrow-lane scooter delivery chaos",
                            illustration: AnyView(ScooterIllustration())
                        )
                    }
                    .padding(.horizontal, 20)
                    .padding(.bottom, 8)
                }
                leaderboardButton
                    .padding(.horizontal, 28)
                    .padding(.bottom, 18)
            }
        }
    }

    private var titleStack: some View {
        VStack(spacing: 2) {
            depthTitle("ROAD", size: 34)
            depthTitle("RAGE", size: 42)
            HStack(spacing: 10) {
                BurstAccent()
                Text("WALLAH")
                    .font(.system(size: 40, weight: .black, design: .rounded))
                    .foregroundColor(ArcadeTheme.wallahGold)
                    .shadow(color: Color.black.opacity(0.45), radius: 0, x: 0, y: 3)
                    .overlay(
                        Text("WALLAH")
                            .font(.system(size: 40, weight: .black, design: .rounded))
                            .foregroundColor(.clear)
                            .shadow(color: Color(hex: 0x7A3E08), radius: 0, x: 0, y: 1)
                    )
                BurstAccent()
                    .scaleEffect(x: -1, y: 1)
            }
            Text("—  •  Indian Street Arcade  •  —")
                .font(.system(size: 13, weight: .semibold, design: .rounded))
                .tracking(0.6)
                .foregroundColor(Color.white.opacity(0.88))
                .padding(.top, 6)
        }
    }

    private func depthTitle(_ text: String, size: CGFloat) -> some View {
        Text(text)
            .font(.system(size: size, weight: .heavy, design: .rounded))
            .foregroundColor(.white)
            .shadow(color: Color.black.opacity(0.35), radius: 0, x: 0, y: 4)
            .shadow(color: ArcadeTheme.twilight.opacity(0.55), radius: 8, y: 6)
    }

    private var leaderboardButton: some View {
        Button {
            gameState.showLeaderboard()
        } label: {
            HStack(spacing: 10) {
                Image(systemName: "trophy.fill")
                    .font(.system(size: 16, weight: .bold))
                Text("Leaderboard")
                    .font(.system(.headline, design: .rounded).weight(.bold))
            }
            .foregroundColor(.white)
            .frame(maxWidth: .infinity)
            .padding(.vertical, 14)
            .background(
                Capsule()
                    .fill(.ultraThinMaterial)
                    .overlay(Capsule().stroke(Color.white.opacity(0.35), lineWidth: 1))
                    .shadow(color: Color.black.opacity(0.18), radius: 10, y: 4)
            )
        }
    }
}

private struct DabbawalaModeCard: View {
    let title: String
    let subtitle: String
    let action: () -> Void

    var body: some View {
        Button(action: action) {
            HStack(spacing: 12) {
                TiffinBicycleIllustration()
                    .frame(width: 86, height: 78)
                VStack(alignment: .leading, spacing: 6) {
                    Text(title)
                        .font(.system(size: 22, weight: .heavy, design: .rounded))
                        .foregroundColor(ArcadeTheme.ink)
                    Text(subtitle)
                        .font(.system(.footnote, design: .rounded).weight(.semibold))
                        .foregroundColor(ArcadeTheme.ink.opacity(0.7))
                    playPill
                }
                Spacer(minLength: 0)
            }
            .padding(14)
            .background(
                RoundedRectangle(cornerRadius: 24, style: .continuous)
                    .fill(
                        LinearGradient(
                            colors: [ArcadeTheme.cream, ArcadeTheme.creamGold],
                            startPoint: .topLeading,
                            endPoint: .bottomTrailing
                        )
                    )
                    .overlay(
                        RoundedRectangle(cornerRadius: 24, style: .continuous)
                            .stroke(ArcadeTheme.wallahGold, lineWidth: 3)
                    )
                    .shadow(color: ArcadeTheme.wallahGold.opacity(0.35), radius: 14, y: 6)
            )
        }
        .buttonStyle(.plain)
    }

    private var playPill: some View {
        HStack(spacing: 6) {
            Text("▶")
                .font(.system(size: 11, weight: .black))
            Text("PLAY")
                .font(.system(size: 13, weight: .black, design: .rounded))
                .tracking(0.8)
        }
        .foregroundColor(.white)
        .padding(.horizontal, 14)
        .padding(.vertical, 7)
        .background(
            Capsule()
                .fill(
                    LinearGradient(
                        colors: [ArcadeTheme.playGreen, ArcadeTheme.playGreenDeep],
                        startPoint: .top,
                        endPoint: .bottom
                    )
                )
                .overlay(
                    Capsule()
                        .fill(
                            LinearGradient(
                                colors: [Color.white.opacity(0.38), Color.clear],
                                startPoint: .top,
                                endPoint: .center
                            )
                        )
                )
                .shadow(color: ArcadeTheme.playGreenDeep.opacity(0.45), radius: 6, y: 3)
        )
        .padding(.top, 2)
    }
}

private struct ComingSoonModeCard: View {
    let title: String
    let subtitle: String
    let illustration: AnyView

    var body: some View {
        HStack(spacing: 12) {
            illustration
                .frame(width: 78, height: 74)
                .opacity(0.9)
            VStack(alignment: .leading, spacing: 6) {
                Text(title)
                    .font(.system(size: 20, weight: .heavy, design: .rounded))
                    .foregroundColor(.white)
                Text(subtitle)
                    .font(.system(.footnote, design: .rounded).weight(.semibold))
                    .foregroundColor(Color.white.opacity(0.72))
                    .fixedSize(horizontal: false, vertical: true)
            }
            Spacer(minLength: 0)
        }
        .padding(14)
        .background(
            RoundedRectangle(cornerRadius: 24, style: .continuous)
                .fill(ArcadeTheme.slateIndigo.opacity(0.62))
                .background(
                    RoundedRectangle(cornerRadius: 24, style: .continuous)
                        .fill(.ultraThinMaterial)
                )
                .overlay(
                    RoundedRectangle(cornerRadius: 24, style: .continuous)
                        .stroke(Color.white.opacity(0.16), lineWidth: 1)
                )
        )
        .overlay(alignment: .topTrailing) {
            HStack(spacing: 5) {
                Image(systemName: "lock.fill")
                    .font(.system(size: 9, weight: .bold))
                Text("COMING SOON")
                    .font(.system(size: 10, weight: .black, design: .rounded))
                    .tracking(0.6)
            }
            .foregroundColor(ArcadeTheme.twilight)
            .padding(.horizontal, 8)
            .padding(.vertical, 5)
            .background(Capsule().fill(ArcadeTheme.wallahGold))
            .padding(10)
        }
        .opacity(0.92)
    }
}

import Combine
import Foundation
import SwiftUI

enum GamePhase: Equatable {
    case modeSelect
    case playing
    case paused
    case gameOver
    case leaderboard
}

struct RunSummary: Equatable {
    var score: Int
    var distanceMeters: Int
    var tiffinsRemaining: Int
    var bestCombo: Int
    var rankTitle: String
    var crashReason: String
    var modeId: String
}

/// UI-facing snapshot of the current run. SceneKit writes here on the main queue.
final class GameState: ObservableObject {
    @Published var phase: GamePhase = .modeSelect
    @Published var selectedModeId: String = DabbawalaDashMode.modeId
    @Published var score: Int = 0
    @Published var distanceMeters: Int = 0
    @Published var combo: Int = 1
    @Published var bestCombo: Int = 1
    @Published var tiffinsRemaining: Int = 4
    @Published var wobbleNormalized: Double = 0
    @Published var balanceSigned: Double = 0
    @Published var chaiBoostCharge: Double = 0
    @Published var chaiBoostActive: Bool = false
    @Published var chaiBoostRemaining: Double = 0
    @Published var dabbaLockRemaining: Double = 0
    @Published var lunchRushRemaining: Double = 0
    @Published var rankTitle: String = MumbaiRank.title(forScore: 0)
    @Published var crashReason: String = ""
    @Published var lastRun: RunSummary?
    @Published var playerName: String = "Dabbawala"
    @Published var boostPulse: Int = 0
    @Published var hornPulse: Int = 0
    @Published var objectiveTitle: String = ""
    @Published var destinationMeters: Int = 0
    @Published var destinationBearing: Double = 0
    @Published var deliveriesCompleted: Int = 0
    @Published var deliveriesTotal: Int = 0
    @Published var hornReady: Bool = true
    @Published var trafficLightRed: Bool = false
    @Published var steerHold: Float = 0

    let localLeaderboard: LocalLeaderboardService
    let gameCenter: GameCenterLeaderboardService

    init(
        localLeaderboard: LocalLeaderboardService = LocalLeaderboardService(),
        gameCenter: GameCenterLeaderboardService = GameCenterLeaderboardService()
    ) {
        self.localLeaderboard = localLeaderboard
        self.gameCenter = gameCenter
    }

    var isRunActive: Bool {
        phase == .playing || phase == .paused
    }

    func showModeSelect() {
        phase = .modeSelect
    }

    func showLeaderboard() {
        phase = .leaderboard
    }

    func startRun(modeId: String) {
        selectedModeId = modeId
        resetRunStats()
        boostPulse = 0
        phase = .playing
    }

    func pauseRun() {
        guard phase == .playing else { return }
        phase = .paused
    }

    func resumeRun() {
        guard phase == .paused else { return }
        phase = .playing
    }

    func requestBoost() {
        guard phase == .playing else { return }
        boostPulse += 1
    }

    func requestHorn() {
        guard phase == .playing else { return }
        hornPulse += 1
    }

    var isOpenRide: Bool {
        ModeCatalog.isOpenRide(selectedModeId)
    }

    func finishRun(reason: String) {
        crashReason = reason
        rankTitle = MumbaiRank.title(forScore: score)
        lastRun = RunSummary(
            score: score,
            distanceMeters: distanceMeters,
            tiffinsRemaining: tiffinsRemaining,
            bestCombo: bestCombo,
            rankTitle: rankTitle,
            crashReason: reason,
            modeId: selectedModeId
        )
        phase = .gameOver
    }

    func applyHUD(
        score: Int,
        distanceMeters: Int,
        combo: Int,
        bestCombo: Int,
        tiffinsRemaining: Int,
        wobbleNormalized: Double,
        balanceSigned: Double,
        chaiBoostCharge: Double,
        chaiBoostActive: Bool,
        chaiBoostRemaining: Double,
        dabbaLockRemaining: Double,
        lunchRushRemaining: Double
    ) {
        self.score = score
        self.distanceMeters = distanceMeters
        self.combo = combo
        self.bestCombo = bestCombo
        self.tiffinsRemaining = tiffinsRemaining
        self.wobbleNormalized = wobbleNormalized
        self.balanceSigned = balanceSigned
        self.chaiBoostCharge = chaiBoostCharge
        self.chaiBoostActive = chaiBoostActive
        self.chaiBoostRemaining = chaiBoostRemaining
        self.dabbaLockRemaining = dabbaLockRemaining
        self.lunchRushRemaining = lunchRushRemaining
        self.rankTitle = MumbaiRank.title(forScore: score)
    }

    func applyNeighborhoodHUD(
        objectiveTitle: String,
        destinationMeters: Int,
        destinationBearing: Double,
        deliveriesCompleted: Int,
        deliveriesTotal: Int,
        hornReady: Bool,
        trafficLightRed: Bool
    ) {
        self.objectiveTitle = objectiveTitle
        self.destinationMeters = destinationMeters
        self.destinationBearing = destinationBearing
        self.deliveriesCompleted = deliveriesCompleted
        self.deliveriesTotal = deliveriesTotal
        self.hornReady = hornReady
        self.trafficLightRed = trafficLightRed
    }

    func submitLastRun() {
        guard let lastRun else { return }
        let name = playerName.trimmingCharacters(in: .whitespacesAndNewlines)
        let entry = LeaderboardEntry(
            playerName: name.isEmpty ? "Dabbawala" : name,
            score: lastRun.score,
            distanceMeters: lastRun.distanceMeters,
            tiffinsRemaining: lastRun.tiffinsRemaining,
            rankTitle: lastRun.rankTitle,
            modeId: lastRun.modeId
        )
        localLeaderboard.submit(entry)
        gameCenter.submit(score: lastRun.score)
    }

    private func resetRunStats() {
        score = 0
        distanceMeters = 0
        combo = 1
        bestCombo = 1
        tiffinsRemaining = 4
        wobbleNormalized = 0
        balanceSigned = 0
        chaiBoostCharge = 0
        chaiBoostActive = false
        chaiBoostRemaining = 0
        dabbaLockRemaining = 0
        lunchRushRemaining = 0
        rankTitle = MumbaiRank.title(forScore: 0)
        crashReason = ""
        lastRun = nil
        hornPulse = 0
        objectiveTitle = ""
        destinationMeters = 0
        destinationBearing = 0
        deliveriesCompleted = 0
        deliveriesTotal = 0
        hornReady = true
        trafficLightRed = false
        steerHold = 0
    }
}

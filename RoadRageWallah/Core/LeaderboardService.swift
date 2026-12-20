import Combine
import Foundation
import GameKit

struct LeaderboardEntry: Codable, Identifiable, Equatable {
    var id: UUID
    var playerName: String
    var score: Int
    var distanceMeters: Int
    var tiffinsRemaining: Int
    var rankTitle: String
    var modeId: String
    var date: Date

    init(
        id: UUID = UUID(),
        playerName: String,
        score: Int,
        distanceMeters: Int,
        tiffinsRemaining: Int,
        rankTitle: String,
        modeId: String,
        date: Date = Date()
    ) {
        self.id = id
        self.playerName = playerName
        self.score = score
        self.distanceMeters = distanceMeters
        self.tiffinsRemaining = tiffinsRemaining
        self.rankTitle = rankTitle
        self.modeId = modeId
        self.date = date
    }
}

protocol LeaderboardService: AnyObject {
    func submit(_ entry: LeaderboardEntry)
    func topEntries(modeId: String, limit: Int) -> [LeaderboardEntry]
    func clear(modeId: String)
}

/// Local UserDefaults board used for Stage 1. Survives launches and needs no network.
final class LocalLeaderboardService: LeaderboardService {
    static let defaultKey = "rrw.leaderboard.entries"

    private let defaults: UserDefaults
    private let storageKey: String
    private let maxStored: Int

    init(
        defaults: UserDefaults = .standard,
        storageKey: String = LocalLeaderboardService.defaultKey,
        maxStored: Int = 50
    ) {
        self.defaults = defaults
        self.storageKey = storageKey
        self.maxStored = maxStored
    }

    func submit(_ entry: LeaderboardEntry) {
        var entries = loadAll()
        entries.append(entry)
        entries.sort { lhs, rhs in
            if lhs.score == rhs.score {
                return lhs.date > rhs.date
            }
            return lhs.score > rhs.score
        }
        if entries.count > maxStored {
            entries = Array(entries.prefix(maxStored))
        }
        saveAll(entries)
    }

    func topEntries(modeId: String, limit: Int) -> [LeaderboardEntry] {
        let filtered = loadAll()
            .filter { $0.modeId == modeId }
            .sorted { lhs, rhs in
                if lhs.score == rhs.score {
                    return lhs.date > rhs.date
                }
                return lhs.score > rhs.score
            }
        return Array(filtered.prefix(max(limit, 0)))
    }

    func clear(modeId: String) {
        let remaining = loadAll().filter { $0.modeId != modeId }
        saveAll(remaining)
    }

    private func loadAll() -> [LeaderboardEntry] {
        guard let data = defaults.data(forKey: storageKey) else {
            return []
        }
        return (try? JSONDecoder().decode([LeaderboardEntry].self, from: data)) ?? []
    }

    private func saveAll(_ entries: [LeaderboardEntry]) {
        if let data = try? JSONEncoder().encode(entries) {
            defaults.set(data, forKey: storageKey)
        }
    }
}

/// Game Center hook for a later stage. Stage 1 keeps local persistence as the source of truth.
final class GameCenterLeaderboardService: NSObject, ObservableObject {
    @Published private(set) var isAuthenticated = false
    @Published private(set) var lastErrorMessage: String?

    static let dabbawalaLeaderboardID = "com.gautamdn.RoadRageWallah.dabbawala.highscore"

    func authenticate() {
        GKLocalPlayer.local.authenticateHandler = { [weak self] _, error in
            DispatchQueue.main.async {
                self?.isAuthenticated = GKLocalPlayer.local.isAuthenticated
                self?.lastErrorMessage = error?.localizedDescription
            }
        }
    }

    func submit(score: Int, leaderboardID: String = GameCenterLeaderboardService.dabbawalaLeaderboardID) {
        guard GKLocalPlayer.local.isAuthenticated else { return }
        GKLeaderboard.submitScore(
            score,
            context: 0,
            player: GKLocalPlayer.local,
            leaderboardIDs: [leaderboardID]
        ) { [weak self] error in
            DispatchQueue.main.async {
                self?.lastErrorMessage = error?.localizedDescription
            }
        }
    }
}

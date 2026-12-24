import Foundation
import SceneKit
import SwiftUI

/// Shared contract for every Road Rage Wallah street-arcade mode.
protocol GameMode {
    var id: String { get }
    var title: String { get }
    var subtitle: String { get }
    var city: String { get }
    var stageLabel: String { get }
    var isPlayable: Bool { get }
    var accent: Color { get }
}

/// A mode that can actually start a SceneKit run.
protocol PlayableGameMode: GameMode {
    func makeSession(
        gameState: GameState,
        input: InputController,
        haptics: HapticsManager
    ) -> GameSession
}

/// One live run: owns the SceneKit scene and advances simulation at 60 fps.
protocol GameSession: AnyObject {
    var scene: SCNScene { get }
    var cameraNode: SCNNode { get }
    func start()
    func update(deltaTime: TimeInterval)
    func activateBoost()
    func teardown()
}

enum ModeCatalog {
    static let dabbawalaDash = DabbawalaDashMode()
    static let dabbawalaCircuit = DabbawalaCircuitMode()
    static let airportSprint = AirportSprintMode()
    static let gullyRush = GullyRushMode()

    static var all: [any GameMode] {
        [dabbawalaDash, dabbawalaCircuit, airportSprint, gullyRush]
    }

    static func playableMode(id: String) -> (any PlayableGameMode)? {
        if id == dabbawalaDash.id {
            return dabbawalaDash
        }
        if id == dabbawalaCircuit.id {
            return dabbawalaCircuit
        }
        return nil
    }

    static func isOpenRide(_ id: String) -> Bool {
        id == dabbawalaCircuit.id
    }
}

import Foundation
import SceneKit

/// 60 fps SceneKit loop. Simulation stays on the renderer thread; HUD publishes hop to main.
final class RunnerEngine: NSObject, SCNSceneRendererDelegate {
    private(set) var session: GameSession?
    let input: InputController
    weak var gameState: GameState?

    private var lastTime: TimeInterval?
    private var isRunning = false

    init(input: InputController, gameState: GameState) {
        self.input = input
        self.gameState = gameState
        super.init()
    }

    func attach(session: GameSession) {
        teardown()
        self.session = session
        lastTime = nil
        isRunning = true
        session.start()
    }

    func teardown() {
        isRunning = false
        session?.teardown()
        session = nil
        lastTime = nil
        input.reset()
    }

    func activateBoost() {
        session?.activateBoost()
    }

    func renderer(_ renderer: SCNSceneRenderer, updateAtTime time: TimeInterval) {
        guard isRunning, let session else { return }

        let phase = gameState?.phase
        if phase == .paused || phase == .gameOver || phase == .modeSelect {
            lastTime = time
            return
        }

        let dt: TimeInterval
        if let lastTime {
            dt = min(max(time - lastTime, 0), 1.0 / 20.0)
        } else {
            dt = 1.0 / 60.0
        }
        lastTime = time
        session.update(deltaTime: dt)
    }
}

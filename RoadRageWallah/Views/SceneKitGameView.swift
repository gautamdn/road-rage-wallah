import SceneKit
import SwiftUI
import UIKit

struct SceneKitGameView: UIViewRepresentable {
    @EnvironmentObject private var gameState: GameState

    func makeCoordinator() -> Coordinator {
        Coordinator(gameState: gameState)
    }

    func makeUIView(context: Context) -> SCNView {
        let view = SCNView()
        view.backgroundColor = UIColor(hex: 0x5EB6F0)
        view.antialiasingMode = .multisampling4X
        view.preferredFramesPerSecond = 60
        view.rendersContinuously = true
        view.isPlaying = true
        view.autoenablesDefaultLighting = false
        view.delegate = context.coordinator.engine
        context.coordinator.attach(to: view)
        context.coordinator.installGestures(on: view)
        return view
    }

    func updateUIView(_ uiView: SCNView, context: Context) {
        context.coordinator.gameState = gameState
        context.coordinator.engine.gameState = gameState
        if gameState.phase == .playing, context.coordinator.engine.session == nil {
            context.coordinator.startSession(on: uiView)
        }
        if gameState.boostPulse != context.coordinator.lastBoostPulse {
            context.coordinator.lastBoostPulse = gameState.boostPulse
            context.coordinator.engine.activateBoost()
        }
        if gameState.phase == .modeSelect || gameState.phase == .gameOver || gameState.phase == .leaderboard {
            context.coordinator.stopSession()
            uiView.scene = nil
        }
        uiView.isPlaying = gameState.phase == .playing
    }

    static func dismantleUIView(_ uiView: SCNView, coordinator: Coordinator) {
        coordinator.stopSession()
        uiView.delegate = nil
        uiView.scene = nil
    }

    final class Coordinator: NSObject {
        var gameState: GameState
        let input = InputController()
        let haptics = HapticsManager()
        let engine: RunnerEngine
        var lastBoostPulse = 0

        init(gameState: GameState) {
            self.gameState = gameState
            self.engine = RunnerEngine(input: input, gameState: gameState)
            super.init()
        }

        func attach(to view: SCNView) {
            if gameState.phase == .playing {
                startSession(on: view)
            }
        }

        func startSession(on view: SCNView) {
            guard let mode = ModeCatalog.playableMode(id: gameState.selectedModeId) else { return }
            let session = mode.makeSession(gameState: gameState, input: input, haptics: haptics)
            view.scene = session.scene
            view.pointOfView = session.cameraNode
            engine.attach(session: session)
        }

        func stopSession() {
            engine.teardown()
        }

        func installGestures(on view: SCNView) {
            let directions: [(UISwipeGestureRecognizer.Direction, GameInput)] = [
                (.left, .swipeLeft),
                (.right, .swipeRight),
                (.up, .swipeUp),
                (.down, .swipeDown)
            ]
            for (direction, inputEvent) in directions {
                let swipe = UISwipeGestureRecognizer(target: self, action: #selector(handleSwipe(_:)))
                swipe.direction = direction
                swipe.cancelsTouchesInView = false
                view.addGestureRecognizer(swipe)
                swipe.accessibilityHint = String(describing: inputEvent)
            }
            let tap = UITapGestureRecognizer(target: self, action: #selector(handleTap(_:)))
            tap.cancelsTouchesInView = false
            view.addGestureRecognizer(tap)
        }

        @objc private func handleSwipe(_ gesture: UISwipeGestureRecognizer) {
            guard gameState.phase == .playing else { return }
            switch gesture.direction {
            case .left:
                input.enqueue(.swipeLeft)
            case .right:
                input.enqueue(.swipeRight)
            case .up:
                input.enqueue(.swipeUp)
            case .down:
                input.enqueue(.swipeDown)
            default:
                break
            }
        }

        @objc private func handleTap(_ gesture: UITapGestureRecognizer) {
            guard gameState.phase == .playing else { return }
            input.enqueue(.tap)
        }
    }
}

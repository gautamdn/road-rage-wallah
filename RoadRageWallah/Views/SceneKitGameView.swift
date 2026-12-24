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
        if gameState.isOpenRide {
            if gameState.hornPulse != context.coordinator.lastHornPulse {
                context.coordinator.lastHornPulse = gameState.hornPulse
                context.coordinator.input.enqueue(.tap)
            }
            context.coordinator.input.setHoldSteerAxis(gameState.steerHold)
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
        var lastHornPulse = 0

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

        private var panConsumed = false

        func installGestures(on view: SCNView) {
            let pan = UIPanGestureRecognizer(target: self, action: #selector(handlePan(_:)))
            pan.maximumNumberOfTouches = 1
            pan.cancelsTouchesInView = false
            view.addGestureRecognizer(pan)

            let tap = UITapGestureRecognizer(target: self, action: #selector(handleTap(_:)))
            tap.cancelsTouchesInView = false
            view.addGestureRecognizer(tap)
        }

        @objc private func handlePan(_ gesture: UIPanGestureRecognizer) {
            guard gameState.phase == .playing else { return }
            if gameState.isOpenRide {
                handleOpenRidePan(gesture)
                return
            }
            switch gesture.state {
            case .began:
                panConsumed = false
            case .changed:
                guard !panConsumed else { return }
                let translation = gesture.translation(in: gesture.view)
                if let event = SwipeClassifier.classify(
                    dx: translation.x,
                    dy: translation.y,
                    threshold: SwipeClassifier.distanceThreshold
                ) {
                    panConsumed = true
                    input.enqueue(event)
                }
            case .ended, .cancelled:
                guard !panConsumed else { return }
                let velocity = gesture.velocity(in: gesture.view)
                if let event = SwipeClassifier.classify(
                    dx: velocity.x,
                    dy: velocity.y,
                    threshold: SwipeClassifier.flickThreshold
                ) {
                    panConsumed = true
                    input.enqueue(event)
                }
            default:
                break
            }
        }

        private func handleOpenRidePan(_ gesture: UIPanGestureRecognizer) {
            switch gesture.state {
            case .began:
                panConsumed = false
            case .changed:
                let translation = gesture.translation(in: gesture.view)
                if !panConsumed, translation.y > 28, abs(translation.y) > abs(translation.x) {
                    panConsumed = true
                    input.enqueue(.swipeDown)
                    input.setSteerAxis(0)
                    return
                }
                let axis = Float(max(-1, min(1, translation.x / 78)))
                input.setSteerAxis(axis)
            case .ended, .cancelled:
                input.setSteerAxis(0)
                panConsumed = false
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

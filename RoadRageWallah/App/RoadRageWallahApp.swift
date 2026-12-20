import SwiftUI

@main
struct RoadRageWallahApp: App {
    @StateObject private var gameState = GameState()

    var body: some Scene {
        WindowGroup {
            ContentView()
                .environmentObject(gameState)
                .preferredColorScheme(.light)
                .statusBarHidden(true)
        }
    }
}

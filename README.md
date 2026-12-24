# Road Rage Wallah

Bright, playful, stylized low-poly 3D Indian street-arcade game for **iOS 16+**, built with native **SwiftUI + SceneKit**. Stage 1 ships the flagship Mumbai mode **Dabbawala Dash**.

No third-party packages. Swift 5.9. Portrait iPhone and iPad.

## Stage 1 — Dabbawala Dash (Mumbai)

Ride a dabbawala bicycle down a three-lane Mumbai street with a wobbling 4-tier steel tiffin stack. The home screen, HUD, and SceneKit world use a Mumbai twilight-to-marigold arcade look with Art Deco storefronts, Kaali-Peeli taxis, and cutting-chai boosts.

- Swipe left / right to change lanes (the pan registers as soon as the finger travels far enough)
- Swipe up to jump potholes, monsoon puddles, and handcarts
- Swipe down to steady the dabba stack
- Collect **Cutting Chai** and tap **BOOST** (or tap the road) for a nitro burst
- **Steel Dabba Lock** stabilizes the stack
- **Lunch Rush** doubles combo scoring
- Spill every tiffin, or hit a Kaali-Peeli taxi / handcart, and the run ends

Rank titles:

| Score | Title |
| --- | --- |
| 0–799 | Dadar Rookie |
| 800–2199 | Bandra Hustler |
| 2200–4999 | Lower Parel Pro |
| 5000+ | Churchgate Legend |

**Dabbawala Circuit** is a separate Mode Select entry: a small open 3D Mumbai neighborhood with free steering, junctions, a gully, and lunch pickups / drop-offs. Dabbawala Dash stays the lane-based Stage 1 run.

Stage 2 **Airport Sprint — Bengaluru** and Stage 3 **10-Min Gully Rush** appear in Mode Select as Coming Soon.

## Requirements

- Xcode 15+
- iOS 16.0+ SDK
- Optional: [XcodeGen](https://github.com/yonaskolb/XcodeGen) if you want to regenerate the project file

## Open and run

1. Clone this repository.
2. Open `RoadRageWallah.xcodeproj` in Xcode.
3. Select an iPhone or iPad simulator (or a device with your signing team).
4. Run the **RoadRageWallah** scheme.

The checked-in `project.pbxproj` is ready to open. If you add or rename Swift files, regenerate with XcodeGen:

```bash
brew install xcodegen
xcodegen generate
```

`project.yml` is the source of truth for that generate step.

## Architecture

```
RoadRageWallah/
  App/RoadRageWallahApp.swift
  Core/
    GameMode.swift              Mode plugin protocol + catalog
    GameState.swift             SwiftUI ObservableObject run state
    RunnerEngine.swift          60 fps SCNSceneRendererDelegate loop
    InputController.swift       Swipe/tap queue + lane clamping
    RideFeel.swift              Lane spring, speed smoothing, collision overlap
    HapticsManager.swift        UIKit feedback
    LeaderboardService.swift    Local UserDefaults board + Game Center stub
  Modes/
    DabbawalaDash/              Fully playable Stage 1 mode
    DabbawalaCircuit/           Open 3D neighborhood slice with free steering
    UpcomingModes.swift         Stage 2 / Stage 3 metadata
  Views/                        Mode select, SceneKit host, HUD, game over, leaderboard, arcade theme
RoadRageWallahTests/            Balance, scoring, lanes, leaderboard
```

`PlayableGameMode` builds a `GameSession`. `RunnerEngine` ticks that session from SceneKit's render loop. HUD values publish back onto `GameState` on the main queue.

Leaderboard scores persist locally through `LocalLeaderboardService`. `GameCenterLeaderboardService` authenticates and submits when Game Center is available; Stage 1 does not require a Game Center entitlement to play.

## TestFlight

GitHub Actions can archive, sign, and upload a Release build to App Store Connect. See [docs/testflight.md](docs/testflight.md) for the required secrets and Apple setup. Marketing version stays `1.0.0`; CI assigns a build number higher than `1`.

## Tests

In Xcode, choose Product → Test, or:

```bash
xcodebuild test -scheme RoadRageWallah -destination 'platform=iOS Simulator,name=iPhone 15'
```

Coverage includes `TiffinBalanceSystem`, scoring / combo / Mumbai ranks, lane clamping, ride feel (lane spring, speed ramp, world-X collisions, swipe classification), neighborhood roads / deliveries / horn timing, and `LocalLeaderboardService`.

## Controls reminder

Dabbawala Dash:

| Input | Action |
| --- | --- |
| Swipe left / right | Change lane |
| Swipe up | Jump |
| Swipe down | Steady tiffins |
| Tap / BOOST | Cutting Chai nitro |
| PAUSE | Hold the run |

Dabbawala Circuit:

| Input | Action |
| --- | --- |
| Drag left / right, or hold ◀ ▶ | Steer through streets, junctions, and the gully |
| Swipe down | Steady tiffins |
| HORN or tap | Nudge a scooter, cow, or pedestrian ahead |
| BOOST | Cutting Chai nitro |
| PAUSE | Hold the run |

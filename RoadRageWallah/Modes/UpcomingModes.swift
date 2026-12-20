import SwiftUI

/// Stage 2 stub shown as Coming Soon in Mode Select.
struct AirportSprintMode: GameMode {
    let id = "airport-sprint"
    let title = "Airport Sprint"
    let subtitle = "Bengaluru terminal dash — boarding soon."
    let city = "Bengaluru"
    let stageLabel = "Stage 2"
    let isPlayable = false
    let accent = Color(red: 0.28, green: 0.62, blue: 0.86)
}

/// Stage 3 stub shown as Coming Soon in Mode Select.
struct GullyRushMode: GameMode {
    let id = "gully-rush"
    let title = "10-Min Gully Rush"
    let subtitle = "Thread the gullies before the delivery clock hits zero."
    let city = "Old City Gullies"
    let stageLabel = "Stage 3"
    let isPlayable = false
    let accent = Color(red: 0.86, green: 0.38, blue: 0.48)
}

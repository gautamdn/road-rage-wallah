import UIKit

/// Lightweight UIKit haptics for lane snaps, wobble drops, pickups, and crashes.
final class HapticsManager {
    private let light = UIImpactFeedbackGenerator(style: .light)
    private let medium = UIImpactFeedbackGenerator(style: .medium)
    private let heavy = UIImpactFeedbackGenerator(style: .heavy)
    private let notify = UINotificationFeedbackGenerator()

    init() {
        prepare()
    }

    func prepare() {
        light.prepare()
        medium.prepare()
        heavy.prepare()
        notify.prepare()
    }

    func laneChange() {
        light.impactOccurred()
        light.prepare()
    }

    func jump() {
        medium.impactOccurred()
        medium.prepare()
    }

    func landing() {
        light.impactOccurred(intensity: 0.85)
        light.prepare()
    }

    func steady() {
        light.impactOccurred(intensity: 0.7)
        light.prepare()
    }

    func pickup() {
        notify.notificationOccurred(.success)
        notify.prepare()
    }

    func tiffinDrop() {
        heavy.impactOccurred()
        heavy.prepare()
    }

    func crash() {
        notify.notificationOccurred(.error)
        notify.prepare()
    }

    func boost() {
        medium.impactOccurred(intensity: 1.0)
        medium.prepare()
    }

    func horn() {
        medium.impactOccurred(intensity: 0.9)
        medium.prepare()
    }
}

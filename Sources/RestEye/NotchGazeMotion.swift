import CoreGraphics
import Foundation

struct NotchGazeMotion {
    struct PointerSample {
        let location: CGPoint
        let offset: CGSize
    }

    private(set) var pupils: CGSize = .zero
    private var pupilAim: CGSize = .zero
    private var lastLocation: CGPoint?
    private var lastMovedAt: TimeInterval = 0
    private var lastFrame: TimeInterval?

    mutating func update(pointer: PointerSample?, at time: TimeInterval) {
        let elapsed = lastFrame.map { time - $0 } ?? 0
        lastFrame = time

        // Use the pointer position, since the pupil offset can stop changing at its travel limit.
        if pointer?.location != lastLocation {
            lastLocation = pointer?.location
            lastMovedAt = time
        }
        let target = time - lastMovedAt < 1 ? pointer?.offset ?? .zero : .zero
        update(toward: target, elapsed: elapsed)
    }

    mutating func update(toward target: CGSize, elapsed: TimeInterval) {
        // A missed sample must not turn into a large jump on the next frame.
        let step = min(max(0, elapsed), 1.0 / 30)
        // Filter the aim separately so visible pupils slow down before reversing.
        pupilAim = approach(pupilAim, target, step: step, response: 0.072, speed: 0.24)
        pupils = approach(pupils, pupilAim, step: step, response: 0.052, speed: 0.24)
    }

    private func approach(_ current: CGSize, _ target: CGSize, step: TimeInterval,
                          response: TimeInterval, speed: CGFloat) -> CGSize {
        let dx = target.width - current.width
        let dy = target.height - current.height
        let distance = hypot(dx, dy)
        guard distance > 0 else { return target }
        let fraction = min(1 - exp(-step / response), speed * step / distance)
        let next = CGSize(width: current.width + dx * fraction, height: current.height + dy * fraction)
        return distance < 0.00025 && distance <= speed * step ? target : next
    }
}

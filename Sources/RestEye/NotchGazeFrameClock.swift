import AppKit
import QuartzCore

@MainActor final class NotchGazeFrameClock: NSObject {
    let frames: AsyncStream<TimeInterval>
    private let continuation: AsyncStream<TimeInterval>.Continuation
    private var stopUpdates: (() -> Void)?

    init(window: NSWindow?) {
        (frames, continuation) = AsyncStream.makeStream(bufferingPolicy: .bufferingNewest(1))
        super.init()

        if #available(macOS 14, *), let window {
            let link = window.displayLink(target: self, selector: #selector(refresh(_:)))
            let maximum = Float(max(1, window.screen?.maximumFramesPerSecond ?? 60))
            link.preferredFrameRateRange = CAFrameRateRange(
                minimum: min(60, maximum), maximum: maximum, preferred: maximum
            )
            link.add(to: .main, forMode: .common)
            stopUpdates = { link.invalidate() }
        } else {
            let timer = Timer(timeInterval: 1.0 / 60, repeats: true) { [continuation] _ in
                continuation.yield(CACurrentMediaTime())
            }
            RunLoop.main.add(timer, forMode: .common)
            stopUpdates = { timer.invalidate() }
        }
    }

    @available(macOS 14, *)
    @objc private func refresh(_ link: CADisplayLink) {
        continuation.yield(link.targetTimestamp)
    }

    func stop() {
        stopUpdates?()
        stopUpdates = nil
        continuation.finish()
    }
}

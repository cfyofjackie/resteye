import CoreGraphics
import Foundation

enum IdleTransition: Equatable {
    case unchanged
    case becameIdle
    case returnedActive
}

/// Tracks whether the user is actively providing keyboard/mouse/trackpad input.
///
/// Uses input idle duration rather than CPU/agent activity so automated tasks
/// running while the user is away do not keep advancing rest timers.
struct IdleActivityPolicy: Equatable {
    static let defaultThresholdSeconds: TimeInterval = 5 * 60

    var isEnabled: Bool
    var thresholdSeconds: TimeInterval
    private(set) var isIdle = false

    init(isEnabled: Bool = true, thresholdSeconds: TimeInterval = Self.defaultThresholdSeconds) {
        self.isEnabled = isEnabled
        self.thresholdSeconds = max(1, thresholdSeconds)
    }

    mutating func setEnabled(_ enabled: Bool) -> IdleTransition {
        guard isEnabled != enabled else { return .unchanged }
        isEnabled = enabled
        if !enabled && isIdle {
            isIdle = false
            return .returnedActive
        }
        return .unchanged
    }

    mutating func update(idleSeconds: TimeInterval?) -> IdleTransition {
        guard isEnabled else {
            if isIdle {
                isIdle = false
                return .returnedActive
            }
            return .unchanged
        }
        guard let idleSeconds, idleSeconds.isFinite, idleSeconds >= 0 else { return .unchanged }
        if !isIdle && idleSeconds >= thresholdSeconds {
            isIdle = true
            return .becameIdle
        }
        if isIdle && idleSeconds < thresholdSeconds {
            isIdle = false
            return .returnedActive
        }
        return .unchanged
    }

    mutating func reset() {
        isIdle = false
    }
}

enum SystemIdleTime {
    /// Returns seconds since the last user input event (keyboard, mouse, trackpad).
    /// Requires no Accessibility or Screen Recording permissions on macOS.
    static func secondsSinceLastInput() -> TimeInterval? {
        // CoreGraphics defines kCGAnyInputEventType as the all-bits-set CGEventType.
        guard let inputEvent = CGEventType(rawValue: UInt32.max) else { return nil }
        let seconds = CGEventSource.secondsSinceLastEventType(.combinedSessionState, eventType: inputEvent)
        return seconds.isFinite && seconds >= 0 ? seconds : nil
    }
}

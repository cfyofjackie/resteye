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

    mutating func update(idleSeconds: TimeInterval) -> IdleTransition {
        guard isEnabled else {
            if isIdle {
                isIdle = false
                return .returnedActive
            }
            return .unchanged
        }
        let clamped = max(0, idleSeconds)
        if !isIdle && clamped >= thresholdSeconds {
            isIdle = true
            return .becameIdle
        }
        if isIdle && clamped < thresholdSeconds {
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
    static func secondsSinceLastInput() -> TimeInterval {
        let types: [CGEventType] = [
            .keyDown,
            .keyUp,
            .flagsChanged,
            .mouseMoved,
            .leftMouseDown,
            .leftMouseUp,
            .leftMouseDragged,
            .rightMouseDown,
            .rightMouseUp,
            .rightMouseDragged,
            .otherMouseDown,
            .otherMouseUp,
            .scrollWheel,
        ]
        var minimum = CGEventSource.secondsSinceLastEventType(.combinedSessionState, eventType: .null)
        if !minimum.isFinite || minimum < 0 {
            minimum = .infinity
        }
        for type in types {
            let value = CGEventSource.secondsSinceLastEventType(.combinedSessionState, eventType: type)
            if value.isFinite && value >= 0 {
                minimum = min(minimum, value)
            }
        }
        return minimum.isFinite ? minimum : 0
    }
}

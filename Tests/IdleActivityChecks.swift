import CoreGraphics
import Foundation

@main
struct IdleActivityChecks {
    static func main() {
        var policy = IdleActivityPolicy(isEnabled: true, thresholdSeconds: 300)

        precondition(policy.update(idleSeconds: 0) == .unchanged && !policy.isIdle)
        precondition(policy.update(idleSeconds: 299) == .unchanged && !policy.isIdle)
        precondition(policy.update(idleSeconds: 300) == .becameIdle && policy.isIdle)
        precondition(policy.update(idleSeconds: 420) == .unchanged && policy.isIdle)

        for sample: TimeInterval? in [nil, -.infinity, .infinity, .nan, -1] {
            precondition(policy.update(idleSeconds: sample) == .unchanged && policy.isIdle)
        }

        // Returning active resets idle state once.
        precondition(policy.update(idleSeconds: 1.5) == .returnedActive && !policy.isIdle)
        precondition(policy.update(idleSeconds: 10) == .unchanged && !policy.isIdle)

        precondition(policy.update(idleSeconds: nil) == .unchanged && !policy.isIdle)

        // Disabling while idle clears idle state cleanly.
        precondition(policy.update(idleSeconds: 310) == .becameIdle && policy.isIdle)
        precondition(policy.setEnabled(false) == .returnedActive && !policy.isIdle)
        precondition(policy.update(idleSeconds: 999) == .unchanged && !policy.isIdle)

        // Re-enabling honors threshold again.
        precondition(policy.setEnabled(true) == .unchanged && !policy.isIdle)
        precondition(policy.update(idleSeconds: 300) == .becameIdle && policy.isIdle)

        // The SDK's Swift enum must accept the CoreGraphics any-input sentinel.
        precondition(CGEventType(rawValue: UInt32.max) != nil)
        print("PASS: IdleActivityChecks")
    }
}

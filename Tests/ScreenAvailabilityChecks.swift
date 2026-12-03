import AppKit

@main struct ScreenAvailabilityChecks {
    @MainActor static func main() {
        _ = NSApplication.shared
        var policy = ScreenAvailabilityPolicy()
        var state = ScreenAvailabilityState()
        precondition(policy.update(state) == .unchanged)
        state.screenLocked = true
        precondition(policy.update(state) == .suspended)
        precondition(policy.update(state) == .unchanged)
        state.displaysSleeping = true
        state.systemSleeping = true
        precondition(policy.update(state) == .unchanged)
        state.systemSleeping = false
        precondition(policy.update(state) == .unchanged && policy.unavailable)
        state.displaysSleeping = false
        precondition(policy.update(state) == .unchanged && policy.unavailable)
        state.screenLocked = false
        precondition(policy.update(state) == .resumed)
        precondition(policy.update(state) == .unchanged)

        // Every overlapping combination must stay blocked until its last reason clears.
        for mask in 1..<16 {
            var p = ScreenAvailabilityPolicy()
            var s = ScreenAvailabilityState(systemSleeping: mask & 1 != 0,
                                            displaysSleeping: mask & 2 != 0,
                                            screenLocked: mask & 4 != 0,
                                            sessionInactive: mask & 8 != 0)
            precondition(p.update(s) == .suspended)
            s.systemSleeping = false
            _ = p.update(s)
            s.displaysSleeping = false
            _ = p.update(s)
            s.sessionInactive = false
            _ = p.update(s)
            precondition(p.unavailable == s.screenLocked)
            s.screenLocked = false
            _ = p.update(s)
            precondition(!p.unavailable)
        }

        // Use the current app model, not a second copy of its timer implementation.
        let model = ReminderModel(monitorScreen: false)
        var due = 0
        var blinkDue = 0
        var suspensions = 0
        var rest = EyeRestSession()
        rest.start(activity: .closedEyes)
        model.onDue = { due += 1 }
        model.onBlinkDue = { blinkDue += 1; return true }
        model.onScreenUnavailable = { suspensions += 1; rest.cancel() }
        model.remaining = 15 * 60
        model.blinkRemaining = 120
        let locked = ScreenAvailabilityState(screenLocked: true)
        model.updateScreenAvailability(locked)
        model.tick(now: Date().addingTimeInterval(12 * 60))
        precondition(model.remaining == 15 * 60 && model.blinkRemaining == 120)
        precondition(due == 0 && blinkDue == 0 && suspensions == 1)
        precondition(!rest.running && !rest.tick(now: Date().addingTimeInterval(30)))
        model.updateScreenAvailability(locked)
        precondition(suspensions == 1)
        var sleeping = locked
        sleeping.systemSleeping = true; sleeping.displaysSleeping = true
        model.updateScreenAvailability(sleeping)
        sleeping.systemSleeping = false
        model.updateScreenAvailability(sleeping)
        sleeping.displaysSleeping = false
        model.updateScreenAvailability(sleeping)
        precondition(model.remaining == 15 * 60)
        model.paused = true
        model.updateScreenAvailability(ScreenAvailabilityState())
        precondition(model.remaining == model.interval * 60)
        precondition(model.blinkRemaining == model.blinkInterval * 60)
        precondition(model.paused && due == 0 && blinkDue == 0)
        model.remaining = 777
        model.updateScreenAvailability(ScreenAvailabilityState())
        precondition(model.remaining == 777) // Duplicate wake does not restart the timer.

        // Local notification-center posts do not turn off or lock the real display.
        var observed = ScreenAvailabilityState()
        let monitor = ScreenAvailabilityMonitor { observed = $0 }
        let center = NSWorkspace.shared.notificationCenter
        center.post(name: NSWorkspace.willSleepNotification, object: NSWorkspace.shared)
        precondition(observed.systemSleeping)
        center.post(name: NSWorkspace.screensDidSleepNotification, object: NSWorkspace.shared)
        precondition(observed.displaysSleeping && observed.systemSleeping)
        center.post(name: NSWorkspace.sessionDidResignActiveNotification, object: NSWorkspace.shared)
        precondition(observed.sessionInactive)
        withExtendedLifetime(monitor) {}
        print("PASS: overlap, duplicate events, locked wake, frozen timers, fresh intervals, manual pause, session cancellation, workspace observer delivery")
    }
}

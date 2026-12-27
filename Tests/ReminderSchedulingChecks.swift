import AppKit

@main struct ReminderSchedulingChecks {
    @MainActor static func main() {
        _ = NSApplication.shared
        let model = ReminderModel(monitorScreen: false)
        defer { model.stop() }
        model.fullscreenApplicationProvider = { nil }
        model.idleSecondsProvider = { 0 }
        model.restEnabled = true
        model.closedEyesEnabled = true
        model.blinkEnabled = true
        model.waterEnabled = true
        model.standUpEnabled = true
        model.interval = 45
        model.closedEyesInterval = 45
        model.blinkInterval = 5
        model.waterInterval = 45
        model.standUpMinutes = 45

        let base = Date()
        func at(_ seconds: TimeInterval) -> Date { base.addingTimeInterval(seconds) }
        model.restartAllReminders(at: base)

        var shown: [String] = []
        var standUpAttempts = 0
        model.onStandUpDue = {
            standUpAttempts += 1
            guard standUpAttempts > 1 else { return false }
            shown.append("stand")
            return true
        }
        model.onDue = { shown.append("rest"); return true }
        model.onClosedEyesDue = { shown.append("closed"); return true }
        model.onBlinkDue = { shown.append("blink"); return true }
        model.onWaterDue = { shown.append("water"); return true }

        model.tick(now: at(2500))
        precondition(model.continuousActiveSeconds == 2500 && model.standUpRemaining == 200)
        precondition(shown == ["blink"])

        // Make the next blink due in the same tick despite its previously displayed time.
        let collision = 2800.0
        model.tick(now: at(collision))
        precondition(shown == ["blink", "rest"] && standUpAttempts == 1)
        precondition(model.continuousActiveSeconds == 2800 && model.standUpRemaining == 60)
        precondition(model.closedEyesRemaining == 60 && model.blinkRemaining == 60 && model.waterRemaining == 60)

        // Look-away completion restarts only its own schedule.
        model.restCompleted(.lookingAway, source: .automatic, at: at(collision + 20))
        model.tick(now: at(collision + 60))
        precondition(shown.last == "stand" && model.closedEyesRemaining == 60)
        model.restCompleted(.longBreak, source: .automatic, at: at(collision + 123))
        model.tick(now: at(collision + 123))
        precondition(shown.last == "closed" && model.blinkRemaining == 60)

        model.restCompleted(.closedEyes, source: .automatic, at: at(collision + 153))
        model.tick(now: at(collision + 183))
        precondition(shown.last == "blink")
        precondition(model.remaining == 45 * 60 - 163)
        model.tick(now: at(collision + 243))
        precondition(shown == ["blink", "rest", "stand", "closed", "blink", "water"])

        // A closed-eyes failure leaves its cycle due for a short retry.
        model.restEnabled = false
        model.blinkEnabled = false
        model.waterEnabled = false
        model.standUpEnabled = false
        var closedAttempts = 0
        model.onClosedEyesDue = { closedAttempts += 1; return closedAttempts == 2 }
        model.tick(now: at(collision + 153 + 2700))
        precondition(closedAttempts == 1 && model.closedEyesRemaining == 60)
        model.tick(now: at(collision + 153 + 2760))
        precondition(closedAttempts == 2 && model.closedEyesRemaining == 2700)

        // A blocked look-away can retry without preventing a simultaneous lower-priority reminder.
        model.restEnabled = true
        let retryBase = at(10_000)
        model.restartAllReminders(at: retryBase)
        var restAttempts = 0
        model.onDue = { restAttempts += 1; return restAttempts == 2 }
        model.onClosedEyesDue = { closedAttempts += 1; return true }
        model.tick(now: retryBase.addingTimeInterval(2700))
        precondition(restAttempts == 1 && closedAttempts == 3 && model.remaining == 60)
        model.tick(now: retryBase.addingTimeInterval(2760))
        precondition(restAttempts == 2 && model.remaining == 2700)

        model.standUpEnabled = true
        model.restartAllReminders(at: base)
        model.tick(now: at(100))
        model.pause(for: .indefinite, at: at(100))
        model.resume(at: at(200))
        model.restCompleted(.longBreak, source: .manual, at: at(210))
        model.tick(now: at(210))
        precondition(model.continuousActiveSeconds == 110 && model.standUpRemaining == 2590)
        print("PASS: elapsed active time, pause, simultaneous reminders, presentation retries and activity-specific completion")
    }
}

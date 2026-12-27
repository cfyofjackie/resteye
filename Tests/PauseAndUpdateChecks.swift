import AppKit
import Foundation

func check(_ condition: @autoclosure () -> Bool, _ message: String) {
    if !condition() {
        fputs("FAIL: \(message)\n", stderr)
        exit(1)
    }
}

@main struct PauseAndUpdateChecks {
    @MainActor static func main() {
        _ = NSApplication.shared
        let model = ReminderModel(monitorScreen: false)
        defer { model.stop() }

        model.fullscreenApplicationProvider = { nil }
        model.idleSecondsProvider = { nil }
        model.restEnabled = true
        model.waterEnabled = true
        model.waterInterval = 45

        let base = Date(timeIntervalSince1970: 2_000_000)
        model.interval = 20
        model.blinkInterval = 5
        model.blinkEnabled = true
        let initialRemaining = model.remaining
        let initialBlink = model.blinkRemaining
        let initialWater = model.waterRemaining
        var waterShown = 0
        model.onWaterDue = { waterShown += 1; return true }

        // 1. Timed pause: 30 minutes freezes both rest and blink countdowns, then auto-resumes.
        model.pause(for: .minutes30, at: base)
        check(model.paused, "model should be paused")
        check(model.pauseRemaining == 30 * 60, "30-minute pause should initialize remaining seconds")
        check(model.statusText == "已暂停 · 30:00 后恢复", "timed pause status text mismatch: \(model.statusText)")

        model.tick(now: base.addingTimeInterval(15 * 60))
        check(model.paused, "model should still be paused halfway through 30 minutes")
        check(model.pauseRemaining == 15 * 60, "pauseRemaining should count down")
        check(model.remaining == initialRemaining, "rest countdown should stay frozen during timed pause")
        check(model.blinkRemaining == initialBlink, "blink countdown should stay frozen during timed pause")

        model.tick(now: base.addingTimeInterval(30 * 60))
        check(!model.paused, "30-minute pause should auto-resume at expiry")
        check(model.pauseRemaining == nil, "pauseRemaining should clear after auto-resume")
        check(model.remaining == initialRemaining, "rest countdown should resume from frozen value")

        model.tick(now: base.addingTimeInterval(30 * 60 + 10))
        check(model.waterRemaining == initialWater - 10 && waterShown == 0, "water should resume from the frozen deadline")

        // 2. Timed pause: 1 hour formats with hours and supports early manual resume.
        let base2 = base.addingTimeInterval(40 * 60)
        model.pause(for: .hour1, at: base2)
        check(model.paused && model.pauseRemaining == 3600, "1-hour pause should initialize to 3600s")
        check(model.statusText == "已暂停 · 1:00:00 后恢复", "1-hour status text mismatch: \(model.statusText)")
        model.resume(at: base2.addingTimeInterval(60))
        check(!model.paused && model.pauseRemaining == nil, "manual resume should end timed pause early")

        // 3. Indefinite pause never auto-resumes.
        model.pause(for: .indefinite, at: base2.addingTimeInterval(120))
        check(model.paused && model.pauseRemaining == nil, "indefinite pause should have nil remaining")
        check(model.statusText == "提醒已暂停", "indefinite pause status text mismatch: \(model.statusText)")
        model.tick(now: base2.addingTimeInterval(120 + 7200))
        check(model.paused, "indefinite pause should remain paused indefinitely")
        model.resume()
        check(!model.paused, "resume should clear indefinite pause")

        let resumeBase = Date()
        model.blinkEnabled = false
        model.closedEyesEnabled = false
        model.standUpEnabled = false
        model.restEnabled = false
        model.waterEnabled = false
        model.pause(for: .minutes30, at: resumeBase)
        model.tick(now: resumeBase.addingTimeInterval(1800))
        check(!model.paused && model.pauseRemaining == nil, "timed pause should expire with all reminders off")

        model.waterEnabled = true
        model.fullScreenRemindersEnabled = false
        model.fullscreenApplicationProvider = { 1234 }
        model.refreshFullscreen()
        check(model.fullscreenPolicy.suppressesAutomaticReminders, "test fullscreen should suppress reminders")
        model.pause(for: .minutes30, at: resumeBase)
        model.tick(now: resumeBase.addingTimeInterval(1800))
        check(!model.paused && model.pauseRemaining == nil && waterShown == 0, "timed pause should expire while fullscreen is suppressing reminders")

        // 4. SemanticVersion parsing & comparison.
        let v030 = SemanticVersion(string: "0.3.0")
        let v031 = SemanticVersion(string: "v0.3.1")
        let v040 = SemanticVersion(string: "v0.4.0")
        let v100 = SemanticVersion(string: "1.0.0-beta.1")
        check(v030 != nil && v031 != nil && v040 != nil && v100 != nil, "valid semver strings should parse")
        check(v030! < v031! && v031! < v040! && v040! < v100!, "semver ordering should hold")
        check(SemanticVersion(string: "v0.3.0") == v030, "leading v should normalize")
        check(SemanticVersion(string: "not-a-version") == nil, "invalid semver should return nil")

        print("PASS: timed 30m/1h pause, auto-resume under suppression or with all reminders off, early resume, water deadline, indefinite pause, semver comparison")
    }
}

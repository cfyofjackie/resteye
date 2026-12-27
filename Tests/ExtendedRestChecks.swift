import Foundation

@main struct ExtendedRestChecks {
    static func main() {
        let start = Date(timeIntervalSince1970: 0)
        let uptime = ProcessInfo.processInfo.systemUptime
        let deadline = CountdownDeadline(seconds: 30)
        precondition(deadline.secondsLeft(now: Date.distantFuture) < 0)
        precondition((29...31).contains(deadline.secondsLeft(uptime: uptime)))
        precondition((9...11).contains(deadline.secondsLeft(uptime: uptime + 20)))
        precondition((19...21).contains(deadline.advanced(by: 10).secondsLeft(uptime: uptime + 20)))

        var blink = BlinkReminderClock(minutes: 5, now: start)
        precondition(blink.remaining(now: start.addingTimeInterval(299)) == 1)
        blink.postpone(seconds: 30, now: start)
        precondition(blink.remaining(now: start.addingTimeInterval(30)) == 0)

        var combo = EyeRestSession()
        combo.prepare(activity: .combined, duration: 60, now: start)
        precondition(!combo.tick(now: start.addingTimeInterval(3)))
        precondition(combo.phase == .lookingAway && combo.remaining == 20)
        precondition(!combo.tick(now: start.addingTimeInterval(22.9)) && combo.remaining == 1)
        precondition(!combo.tick(now: start.addingTimeInterval(23)))
        precondition(combo.phase == .closedEyes && combo.remaining == 10 && combo.running)
        combo.prepare(activity: .longBreak, now: start.addingTimeInterval(25))
        precondition(!combo.tick(now: start.addingTimeInterval(32.9)) && combo.remaining == 1)
        precondition(combo.tick(now: start.addingTimeInterval(33)) && combo.phase == .finished)
        precondition(!combo.tick(now: start.addingTimeInterval(34)))

        // Delayed ticks retain the original timeline rather than extending a stage.
        combo.cancel(); combo.prepare(activity: .combined, now: start)
        precondition(!combo.tick(now: start.addingTimeInterval(28)))
        precondition(combo.phase == .closedEyes && combo.remaining == 5)
        combo.cancel(); combo.prepare(activity: .combined, now: start)
        precondition(combo.tick(now: start.addingTimeInterval(40)))

        for seconds in [60, 180, 300, 600] {
            var long = EyeRestSession()
            long.prepare(activity: .longBreak, duration: seconds, now: start)
            precondition(!long.tick(now: start.addingTimeInterval(3)))
            precondition(long.phase == .awayFromScreen && long.remaining == seconds)
            long.start(activity: .closedEyes, now: start.addingTimeInterval(4))
            precondition(long.activity == .longBreak)
            precondition(!long.tick(now: start.addingTimeInterval(Double(seconds) + 2.9)))
            precondition(long.remaining == 1)
            precondition(long.tick(now: start.addingTimeInterval(Double(seconds) + 3)))
            precondition(!long.tick(now: start.addingTimeInterval(Double(seconds) + 4)))
        }
        for seconds in [10, 20, 30] {
            var closed = EyeRestSession()
            closed.prepare(activity: .closedEyes, duration: seconds, now: start)
            precondition(!closed.tick(now: start.addingTimeInterval(3)))
            precondition(closed.phase == .closedEyes && closed.remaining == seconds)
            precondition(!closed.tick(now: start.addingTimeInterval(Double(seconds) + 2.9)))
            precondition(closed.tick(now: start.addingTimeInterval(Double(seconds) + 3)))
        }
        var closed = EyeRestSession()
        closed.start(activity: .closedEyes, now: start)
        precondition(closed.remaining == 10)
        closed.cancel()
        closed.start(activity: .closedEyes, duration: 60, now: start)
        precondition(closed.remaining == 10)

        var invalid = EyeRestSession()
        invalid.prepare(activity: .longBreak, duration: -10, now: start)
        precondition(!invalid.tick(now: start.addingTimeInterval(3)) && invalid.remaining == 300)
        for activity in [EyeRestActivity.combined, .longBreak] {
            for cancelledAt in [1.0, 5.0, 25.0] {
                var session = EyeRestSession()
                session.prepare(activity: activity, now: start)
                _ = session.tick(now: start.addingTimeInterval(cancelledAt))
                session.cancel()
                precondition(!session.tick(now: start.addingTimeInterval(1000)))
                precondition(!session.running)
            }
        }
        precondition(EyeRestChoice.random.resolve(using: { true }) == .closedEyes)
        precondition(EyeRestChoice.random.resolve(using: { false }) == .lookingAway)
        precondition(EyeRestChoice.combined.resolve() == .combined)
        print("PASS: combined 20+10 timeline, no early/duplicate completion, delayed ticks, 60-second stand-up, 3/5/10 minute breaks, 10/20/30 second closed eyes, cancellation, random scope")
    }
}

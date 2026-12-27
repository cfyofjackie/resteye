import Foundation

struct CountdownDeadline {
    private let date: Date
    private let uptime: TimeInterval

    init(seconds: TimeInterval, now: Date? = nil) {
        let wallNow = Date()
        date = (now ?? wallNow).addingTimeInterval(seconds)
        uptime = ProcessInfo.processInfo.systemUptime + seconds + (now?.timeIntervalSince(wallNow) ?? 0)
    }

    private init(date: Date, uptime: TimeInterval) {
        self.date = date
        self.uptime = uptime
    }

    func advanced(by seconds: TimeInterval) -> Self {
        Self(date: date.addingTimeInterval(seconds), uptime: uptime + seconds)
    }

    func secondsLeft(now: Date? = nil, uptime currentUptime: TimeInterval = ProcessInfo.processInfo.systemUptime) -> TimeInterval {
        if let now { return date.timeIntervalSince(now) }
        return uptime - currentUptime
    }
}

struct BlinkReminderClock {
    private var deadline: CountdownDeadline

    init(minutes: Int = 5) { deadline = CountdownDeadline(seconds: Double(minutes) * 60) }
    init(minutes: Int = 5, now: Date) { deadline = CountdownDeadline(seconds: Double(minutes) * 60, now: now) }

    func remaining() -> Int { remaining(at: nil) }
    func remaining(now: Date) -> Int { remaining(at: now) }
    func remaining(at now: Date?, uptime: TimeInterval = ProcessInfo.processInfo.systemUptime) -> Int {
        max(0, Int(ceil(deadline.secondsLeft(now: now, uptime: uptime))))
    }

    mutating func reset(minutes: Int) { postpone(seconds: minutes * 60) }
    mutating func reset(minutes: Int, now: Date) { postpone(seconds: minutes * 60, now: now) }
    mutating func postpone(seconds: Int) { postpone(seconds: seconds, at: nil) }
    mutating func postpone(seconds: Int, now: Date) { postpone(seconds: seconds, at: now) }
    mutating func postpone(seconds: Int, at now: Date?) {
        deadline = CountdownDeadline(seconds: Double(seconds), now: now)
    }
}

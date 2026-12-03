import Foundation

struct BlinkReminderClock {
    private var deadline: Date
    init(minutes: Int = 5, now: Date = Date()) { deadline = now.addingTimeInterval(Double(minutes * 60)) }
    func remaining(now: Date = Date()) -> Int { max(0, Int(ceil(deadline.timeIntervalSince(now)))) }
    mutating func reset(minutes: Int, now: Date = Date()) { deadline = now.addingTimeInterval(Double(minutes * 60)) }
    mutating func postpone(seconds: Int, now: Date = Date()) { deadline = now.addingTimeInterval(Double(seconds)) }
}

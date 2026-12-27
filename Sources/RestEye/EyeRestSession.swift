import Foundation

enum RestTriggerSource {
    case automatic, manual
}

enum EyeRestActivity: String {
    case lookingAway, closedEyes, combined, longBreak
}

// Resolve a preference once when a reminder starts; the session keeps that activity.
enum EyeRestChoice: String {
    case lookingAway, closedEyes, combined, random

    func resolve(using randomClosedEyes: () -> Bool = { Bool.random() }) -> EyeRestActivity {
        switch self {
        case .lookingAway: return .lookingAway
        case .closedEyes: return .closedEyes
        case .combined: return .combined
        case .random: return randomClosedEyes() ? .closedEyes : .lookingAway
        }
    }
}

// Tracks a timer only, not whether someone actually performed the activity.
struct EyeRestSession {
    enum Phase: String { case invitation, preparing, lookingAway, closedEyes, awayFromScreen, blinking, finished }
    private(set) var phase: Phase = .invitation
    private(set) var activity: EyeRestActivity = .lookingAway
    private(set) var remaining = 20
    private var deadline: CountdownDeadline?
    private(set) var preparedDuration = 20
    var running: Bool { phase == .preparing || phase == .lookingAway || phase == .closedEyes || phase == .awayFromScreen || phase == .blinking }

    mutating func prepare(activity: EyeRestActivity = .lookingAway, duration: Int? = nil) {
        prepare(activity: activity, duration: duration, at: nil)
    }

    mutating func prepare(activity: EyeRestActivity = .lookingAway, duration: Int? = nil, now: Date) {
        prepare(activity: activity, duration: duration, at: now)
    }

    private mutating func prepare(activity: EyeRestActivity, duration: Int?, at now: Date?) {
        guard phase == .invitation else { return }
        self.activity = activity
        preparedDuration = Self.duration(for: activity, requested: duration)
        phase = .preparing
        remaining = 3
        deadline = CountdownDeadline(seconds: 3, now: now)
    }

    mutating func start(blinking: Bool = false, activity: EyeRestActivity = .lookingAway, duration: Int? = nil) {
        start(blinking: blinking, activity: activity, duration: duration, at: nil)
    }

    mutating func start(blinking: Bool = false, activity: EyeRestActivity = .lookingAway, duration: Int? = nil, now: Date) {
        start(blinking: blinking, activity: activity, duration: duration, at: now)
    }

    private mutating func start(blinking: Bool, activity: EyeRestActivity, duration: Int?, at now: Date?) {
        guard !running || phase == .preparing else { return }
        self.activity = activity
        phase = blinking ? .blinking : Self.firstPhase(for: activity)
        remaining = blinking ? 6 : Self.duration(for: activity, requested: duration)
        deadline = CountdownDeadline(seconds: Double(remaining), now: now)
    }

    // Only completed rest timers notify; blink demos and cancellation stay silent.
    mutating func tick() -> Bool { tick(at: nil) }
    mutating func tick(now: Date) -> Bool { tick(at: now) }

    private mutating func tick(at now: Date?) -> Bool {
        guard running, let deadline = deadline else { return false }
        let secondsLeft = deadline.secondsLeft(now: now)
        if phase == .preparing, secondsLeft <= 0 {
            phase = Self.firstPhase(for: activity)
            self.deadline = deadline.advanced(by: Double(preparedDuration))
            return tick(at: now)
        }
        if activity == .combined, phase == .lookingAway, secondsLeft <= 0 {
            phase = .closedEyes
            self.deadline = deadline.advanced(by: 10)
            return tick(at: now)
        }
        let wasResting = phase == .lookingAway || phase == .closedEyes || phase == .awayFromScreen
        remaining = max(0, Int(ceil(secondsLeft)))
        if remaining == 0 { phase = .finished; self.deadline = nil; return wasResting }
        return false
    }
    private static func firstPhase(for activity: EyeRestActivity) -> Phase {
        switch activity {
        case .closedEyes: return .closedEyes
        case .longBreak: return .awayFromScreen
        case .lookingAway, .combined: return .lookingAway
        }
    }
    private static func duration(for activity: EyeRestActivity, requested: Int?) -> Int {
        let seconds = requested ?? 0
        switch activity {
        case .closedEyes: return [10, 20, 30].contains(seconds) ? seconds : 10
        case .combined: return 20
        case .longBreak: return [60, 180, 300, 600].contains(seconds) ? seconds : 300
        case .lookingAway: return [20, 30, 60].contains(seconds) ? seconds : 20
        }
    }
    mutating func finishEarly() {
        guard running else { return }
        phase = .finished
        remaining = 0
        deadline = nil
    }
    mutating func cancel() { self = EyeRestSession() }
}

import Foundation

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
    private var deadline: Date?
    private(set) var preparedDuration = 20
    var running: Bool { phase == .preparing || phase == .lookingAway || phase == .closedEyes || phase == .awayFromScreen || phase == .blinking }

    mutating func prepare(activity: EyeRestActivity = .lookingAway, duration: Int = 20, now: Date = Date()) {
        guard phase == .invitation else { return }
        self.activity = activity
        preparedDuration = Self.duration(for: activity, requested: duration)
        phase = .preparing
        remaining = 3
        deadline = now.addingTimeInterval(3)
    }

    mutating func start(blinking: Bool = false, activity: EyeRestActivity = .lookingAway, duration: Int = 20, now: Date = Date()) {
        guard !running || phase == .preparing else { return }
        self.activity = activity
        phase = blinking ? .blinking : Self.firstPhase(for: activity)
        remaining = blinking ? 6 : Self.duration(for: activity, requested: duration)
        deadline = now.addingTimeInterval(Double(remaining))
    }
    // Only completed rest timers notify; blink demos and cancellation stay silent.
    mutating func tick(now: Date = Date()) -> Bool {
        guard running, let deadline = deadline else { return false }
        if phase == .preparing, now >= deadline {
            phase = Self.firstPhase(for: activity)
            self.deadline = deadline.addingTimeInterval(Double(preparedDuration))
            return tick(now: now)
        }
        if activity == .combined, phase == .lookingAway, now >= deadline {
            phase = .closedEyes
            self.deadline = deadline.addingTimeInterval(10)
            return tick(now: now)
        }
        let wasResting = phase == .lookingAway || phase == .closedEyes || phase == .awayFromScreen
        remaining = max(0, Int(ceil(deadline.timeIntervalSince(now))))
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
    private static func duration(for activity: EyeRestActivity, requested: Int) -> Int {
        switch activity {
        case .closedEyes: return 10
        case .combined: return 20
        case .longBreak: return [180, 300, 600].contains(requested) ? requested : 300
        case .lookingAway: return [20, 30, 60].contains(requested) ? requested : 20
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

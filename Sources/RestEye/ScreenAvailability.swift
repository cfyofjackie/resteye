import Foundation

struct ScreenAvailabilityState: Equatable {
    var systemSleeping = false
    var displaysSleeping = false
    var screenLocked = false
    var sessionInactive = false

    var unavailable: Bool {
        systemSleeping || displaysSleeping || screenLocked || sessionInactive
    }

    mutating func updateSession(screenLocked: Bool?, onConsole: Bool?) {
        if let screenLocked { self.screenLocked = screenLocked }
        if let onConsole { sessionInactive = !onConsole }
    }
}

struct ScreenAvailabilityPolicy {
    enum Transition { case unchanged, suspended, resumed }
    private(set) var state = ScreenAvailabilityState()
    var unavailable: Bool { state.unavailable }

    mutating func update(_ state: ScreenAvailabilityState) -> Transition {
        let wasUnavailable = unavailable
        self.state = state
        guard wasUnavailable != unavailable else { return .unchanged }
        return unavailable ? .suspended : .resumed
    }
}

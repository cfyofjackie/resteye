import AppKit
import CoreGraphics

// Reads availability flags only, never screen contents, names or credentials.
@MainActor final class ScreenAvailabilityMonitor {
    private var state = ScreenAvailabilityState()
    private var workspaceObservers: [NSObjectProtocol] = []
    private var distributedObservers: [NSObjectProtocol] = []
    private let onChange: (ScreenAvailabilityState) -> Void

    init(onChange: @escaping (ScreenAvailabilityState) -> Void) {
        self.onChange = onChange
        observeWorkspace(NSWorkspace.willSleepNotification) { $0.systemSleeping = true }
        observeWorkspace(NSWorkspace.didWakeNotification) { $0.systemSleeping = false }
        observeWorkspace(NSWorkspace.screensDidSleepNotification) { $0.displaysSleeping = true }
        observeWorkspace(NSWorkspace.screensDidWakeNotification) { $0.displaysSleeping = false }
        observeWorkspace(NSWorkspace.sessionDidResignActiveNotification) { $0.sessionInactive = true }
        observeWorkspace(NSWorkspace.sessionDidBecomeActiveNotification) { $0.sessionInactive = false }

        // macOS emits these distributed notifications, but does not document them
        // as public AppKit API. Also sample the session flag to recover missed events.
        observeDistributed("com.apple.screenIsLocked", locked: true)
        observeDistributed("com.apple.screenIsUnlocked", locked: false)
        refresh()
    }

    deinit {
        for observer in workspaceObservers { NSWorkspace.shared.notificationCenter.removeObserver(observer) }
        for observer in distributedObservers { DistributedNotificationCenter.default().removeObserver(observer) }
    }

    private func observeWorkspace(_ name: NSNotification.Name, change: @escaping (inout ScreenAvailabilityState) -> Void) {
        let observer = NSWorkspace.shared.notificationCenter.addObserver(forName: name, object: nil, queue: .main) { [weak self] _ in
            MainActor.assumeIsolated {
                guard let self else { return }
                change(&self.state)
                // Read all current flags together so waking the system cannot
                // resume reminders before the display and lock screen are ready.
                if self.state.unavailable { self.onChange(self.state) }
                else { self.refresh() }
            }
        }
        workspaceObservers.append(observer)
    }

    private func observeDistributed(_ name: String, locked: Bool) {
        let observer = DistributedNotificationCenter.default().addObserver(forName: .init(name), object: nil, queue: .main) { [weak self] _ in
            MainActor.assumeIsolated {
                guard let self else { return }
                self.state.screenLocked = locked
                // Honor the event immediately; polling reconciles the snapshot later.
                self.onChange(self.state)
            }
        }
        distributedObservers.append(observer)
    }

    func refresh() {
        if let session = CGSessionCopyCurrentDictionary() as? [String: Any] {
            // This lock flag is a macOS implementation detail, not a documented key.
            state.screenLocked = session["CGSSessionScreenIsLocked"] as? Bool ?? false
            if let onConsole = session[kCGSessionOnConsoleKey] as? Bool {
                state.sessionInactive = !onConsole
            }
        }
        if let asleep = Self.allDisplaysSleeping() { state.displaysSleeping = asleep }
        onChange(state)
    }

    private static func allDisplaysSleeping() -> Bool? {
        var count: UInt32 = 0
        guard CGGetOnlineDisplayList(0, nil, &count) == .success, count > 0 else { return nil }
        var displays = [CGDirectDisplayID](repeating: 0, count: Int(count))
        guard CGGetOnlineDisplayList(count, &displays, &count) == .success else { return nil }
        // An awake external display still permits normal use with the lid closed.
        return displays.prefix(Int(count)).allSatisfy { CGDisplayIsAsleep($0) != 0 }
    }
}

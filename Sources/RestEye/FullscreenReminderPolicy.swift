import Foundation

struct FullscreenReminderPolicy {
    var allowsReminders = true
    private(set) var isFullscreen = false
    private(set) var temporarilyPaused = false
    private(set) var applicationPID: pid_t?
    var suppressesAutomaticReminders: Bool { isFullscreen && (!allowsReminders || temporarilyPaused) }

    mutating func update(fullscreen: Bool) {
        update(fullscreen: fullscreen, applicationPID: nil)
    }

    mutating func update(applicationPID: pid_t?) {
        update(fullscreen: applicationPID != nil, applicationPID: applicationPID)
    }

    private mutating func update(fullscreen: Bool, applicationPID: pid_t?) {
        if !fullscreen || self.applicationPID != applicationPID { temporarilyPaused = false }
        isFullscreen = fullscreen
        self.applicationPID = applicationPID
    }
    mutating func toggleTemporaryPause() {
        guard isFullscreen else { return }
        temporarilyPaused.toggle()
    }
}

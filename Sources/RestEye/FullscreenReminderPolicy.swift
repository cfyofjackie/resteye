import Foundation

struct FullscreenReminderPolicy {
    var allowsReminders = true
    private(set) var isFullscreen = false
    private(set) var temporarilyPaused = false
    var suppressesAutomaticReminders: Bool { isFullscreen && (!allowsReminders || temporarilyPaused) }
    mutating func update(fullscreen: Bool) {
        isFullscreen = fullscreen
        if !fullscreen { temporarilyPaused = false }
    }
    mutating func toggleTemporaryPause() {
        guard isFullscreen else { return }
        temporarilyPaused.toggle()
    }
}

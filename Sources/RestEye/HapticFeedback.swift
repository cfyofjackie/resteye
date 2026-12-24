import AppKit

/// Plays subtle multi-pulse trackpad haptic feedback for rest completion.
///
/// macOS Force Touch trackpads only transmit haptics while a finger is resting
/// on the surface, so multiple short pulses make the cue noticeably clearer
/// when the user is looking away or resting with eyes closed.
@MainActor enum HapticFeedback {
    private static var activeTask: Task<Void, Never>?

    static func playRestCompletePulse() {
        activeTask?.cancel()
        activeTask = Task { @MainActor in
            let offsets: [UInt64] = [0, 140_000_000, 180_000_000]
            for delay in offsets {
                if delay > 0 {
                    do { try await Task.sleep(nanoseconds: delay) } catch { return }
                }
                guard !Task.isCancelled else { return }
                NSHapticFeedbackManager.defaultPerformer.perform(.generic, performanceTime: .now)
            }
            activeTask = nil
        }
    }

    static func cancel() {
        activeTask?.cancel()
        activeTask = nil
    }
}

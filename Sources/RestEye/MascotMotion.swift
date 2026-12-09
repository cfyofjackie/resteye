import SwiftUI

// Intent and timing are shared. A character renderer maps this pose to its own art.
enum MascotCue: String, CaseIterable {
    case greeting, notchGreeting, preparing, lookingAway, blinking, closedEyes, stretching, finished, sleeping
}

struct MascotPose: Equatable {
    var eyeOpen: CGFloat = 0
    var gaze: CGFloat = 0
    var smile: CGFloat = 0.7
    var tilt: Double = 0
    var lift: CGFloat = 0
    var scaleX: CGFloat = 1
    var scaleY: CGFloat = 1

    func applying(_ change: MascotPoseChange) -> Self {
        var result = self
        if let value = change.eyeOpen { result.eyeOpen = value }
        if let value = change.gaze { result.gaze = value }
        if let value = change.smile { result.smile = value }
        if let value = change.tilt { result.tilt = value }
        if let value = change.lift { result.lift = value }
        if let value = change.scaleX { result.scaleX = value }
        if let value = change.scaleY { result.scaleY = value }
        return result
    }
}

struct MascotPoseChange {
    var eyeOpen: CGFloat? = nil
    var gaze: CGFloat? = nil
    var smile: CGFloat? = nil
    var tilt: Double? = nil
    var lift: CGFloat? = nil
    var scaleX: CGFloat? = nil
    var scaleY: CGFloat? = nil
}

struct MascotKeyframe {
    var change: MascotPoseChange
    var duration: Double
    var hold: Double = 0
}

enum MascotMotionTemplate {
    static func restingPose(for cue: MascotCue) -> MascotPose {
        switch cue {
        case .lookingAway: return MascotPose(eyeOpen: 1, gaze: -0.025, smile: 0.6)
        case .notchGreeting: return MascotPose(eyeOpen: 1, smile: 1)
        case .preparing, .finished: return MascotPose(eyeOpen: 1, smile: 0.8)
        case .closedEyes: return MascotPose(smile: 0.2)
        case .greeting, .blinking, .stretching, .sleeping: return MascotPose(smile: 0.7)
        }
    }

    static func frames(for cue: MascotCue) -> [MascotKeyframe] {
        switch cue {
        case .notchGreeting:
            return [
                .init(change: .init(eyeOpen: 1, gaze: 0, smile: 1, tilt: 0, lift: 0, scaleX: 1, scaleY: 1), duration: 0.42, hold: 0.16),
                .init(change: .init(gaze: 0.025, tilt: 3), duration: 0.30, hold: 0.36),
                .init(change: .init(gaze: -0.025, tilt: -3), duration: 0.35, hold: 0.38),
                .init(change: .init(gaze: 0, tilt: 0), duration: 0.32, hold: 0.26)
            ]
        case .greeting:
            return [
                .init(change: .init(smile: 1, tilt: 0, lift: 0, scaleX: 1, scaleY: 1), duration: 0.4, hold: 0.25),
                .init(change: .init(eyeOpen: 0.9), duration: 0.38, hold: 0.3),
                .init(change: .init(gaze: 0.025), duration: 0.18, hold: 0.12),
                .init(change: .init(tilt: 3), duration: 0.32, hold: 0.5),
                .init(change: .init(gaze: -0.025), duration: 0.23, hold: 0.12),
                .init(change: .init(tilt: -3), duration: 0.36, hold: 0.55),
                .init(change: .init(gaze: 0), duration: 0.2),
                .init(change: .init(tilt: 0), duration: 0.3, hold: 0.25),
                .init(change: .init(eyeOpen: 0), duration: 0.18)
            ]
        case .preparing:
            return [.init(change: .init(eyeOpen: 1, gaze: 0, smile: 0.8, tilt: 0, lift: 0, scaleX: 1, scaleY: 1), duration: 0.4)]
        case .lookingAway:
            return [
                .init(change: .init(eyeOpen: 1, smile: 0.6, lift: 0, scaleX: 1, scaleY: 1), duration: 0.34),
                .init(change: .init(gaze: -0.025), duration: 0.2, hold: 0.12),
                .init(change: .init(tilt: -3), duration: 0.34)
            ]
        case .blinking:
            let blink: [MascotKeyframe] = [
                .init(change: .init(eyeOpen: 0), duration: 0.17, hold: 0.16),
                .init(change: .init(eyeOpen: 1), duration: 0.36, hold: 0.9)
            ]
            return [.init(change: .init(eyeOpen: 1, gaze: 0, smile: 0.6, tilt: 0, lift: 0, scaleX: 1, scaleY: 1), duration: 0.3, hold: 0.45)]
                + blink + blink
        case .closedEyes:
            return [
                .init(change: .init(gaze: 0), duration: 0.16),
                .init(change: .init(eyeOpen: 0, smile: 0.2), duration: 0.28, hold: 0.2),
                .init(change: .init(tilt: -2, lift: 1, scaleX: 1, scaleY: 1), duration: 0.38)
            ]
        case .stretching:
            return [
                .init(change: .init(eyeOpen: 0, gaze: 0, smile: 0.5, tilt: 0), duration: 0.24),
                .init(change: .init(lift: 2, scaleX: 1.025, scaleY: 0.955), duration: 0.24, hold: 0.12),
                .init(change: .init(tilt: -3, lift: -3, scaleX: 0.97, scaleY: 1.035), duration: 0.42, hold: 0.32),
                .init(change: .init(tilt: 3), duration: 0.42, hold: 0.32),
                .init(change: .init(tilt: 0, lift: 0, scaleX: 1, scaleY: 1), duration: 0.5)
            ]
        case .finished:
            return [
                .init(change: .init(eyeOpen: 1, gaze: 0, smile: 0.8, tilt: 0, lift: 0, scaleX: 1, scaleY: 1), duration: 0.55, hold: 0.25),
                .init(change: .init(lift: 2, scaleY: 0.98), duration: 0.2, hold: 0.1),
                .init(change: .init(lift: 0, scaleY: 1), duration: 0.32)
            ]
        case .sleeping:
            return [.init(change: .init(eyeOpen: 0, gaze: 0, smile: 0.2, tilt: -3, lift: 5, scaleX: 1, scaleY: 1), duration: 0.18)]
        }
    }
}

@MainActor final class MascotMotion: ObservableObject {
    @Published private(set) var pose = MascotPose(smile: 0.2, tilt: -4, lift: 12)

    // Cancellation leaves the current pose in place. The next intent blends from it.
    // Each sequence is finite; hovering never starts an endless performance loop.
    func play(_ cue: MascotCue, reduced: Bool) async {
        guard !Task.isCancelled else { return }
        if reduced {
            pose = MascotMotionTemplate.restingPose(for: cue)
            return
        }
        do {
            for frame in MascotMotionTemplate.frames(for: cue) {
                try Task.checkCancellation()
                withAnimation(.easeInOut(duration: frame.duration)) { pose = pose.applying(frame.change) }
                try await Task.sleep(nanoseconds: UInt64((frame.duration + frame.hold) * 1_000_000_000))
            }
        } catch { return }
    }
}

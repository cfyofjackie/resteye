import SwiftUI

@main struct MascotMotionChecks {
    @MainActor static func main() async throws {
        let motion = MascotMotion()
        let oldGreeting = Task { @MainActor in await motion.play(.greeting, reduced: false) }
        try await Task.sleep(nanoseconds: 35_000_000)
        oldGreeting.cancel()
        await motion.play(.closedEyes, reduced: true)
        let resting = motion.pose
        try await Task.sleep(nanoseconds: 750_000_000)
        precondition(motion.pose == resting, "An interrupted greeting must not overwrite the new rest state")

        for cue in MascotCue.allCases {
            await motion.play(cue, reduced: true)
            precondition(motion.pose.lift == 0 && motion.pose.tilt == 0)
            precondition(motion.pose.scaleX == 1 && motion.pose.scaleY == 1)
            precondition((0...1).contains(motion.pose.eyeOpen))
            let frames = MascotMotionTemplate.frames(for: cue)
            precondition(!frames.isEmpty && frames.count < 20)
            precondition(frames.allSatisfy { $0.duration > 0 && $0.hold >= 0 })
            let final = frames.reduce(MascotPose(scaleX: 0.97, scaleY: 1.035)) { $0.applying($1.change) }
            precondition(final.scaleX == 1 && final.scaleY == 1, "Every intent must clear a previous stretch")
        }

        let shortGreeting = MascotMotionTemplate.frames(for: .notchGreeting)
        let shortDuration = shortGreeting.reduce(0.0) { $0 + $1.duration + $1.hold }
        precondition((2.5...2.6).contains(shortDuration))
        precondition(shortGreeting.compactMap(\.change.gaze) == [0, 0.025, -0.025, 0])
        let handoff = shortGreeting.reduce(MascotPose()) { $0.applying($1.change) }
        precondition(handoff == MascotMotionTemplate.restingPose(for: .notchGreeting),
                     "The greeting must hand off with centered, open eyes and no head tilt")

        // Partial updates keep unrelated pose channels instead of resetting the actor.
        let prior = MascotPose(eyeOpen: 1, gaze: -0.025, tilt: -3)
        let closing = prior.applying(.init(eyeOpen: 0))
        precondition(closing.gaze == prior.gaze && closing.tilt == prior.tilt)
        print("PASS: canceled sequences stay canceled, reduced motion stays still, finite templates, pose continuity, stretch cleanup")
    }
}

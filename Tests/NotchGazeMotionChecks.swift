import CoreGraphics

@main struct NotchGazeMotionChecks {
    static func main() {
        let frame = 1.0 / 60
        let right = CGSize(width: 0.036, height: 0)
        let left = CGSize(width: -right.width, height: 0)
        var motion = NotchGazeMotion()

        for index in 0..<90 {
            let before = motion.pupils.width
            motion.update(toward: (index / 4).isMultiple(of: 2) ? right : left, elapsed: frame)
            precondition(abs(motion.pupils.width - before) <= 0.00401, "Pupil travel must stay capped after reversals")
        }

        motion = NotchGazeMotion()
        for _ in 0..<5 {
            motion.update(toward: right, elapsed: frame)
        }
        var before = motion.pupils.width
        motion.update(toward: right, elapsed: frame)
        var velocity = (motion.pupils.width - before) / frame
        precondition(velocity > 0.15, "Exercise a reversal while the pupil is moving right")
        for index in 0..<20 {
            before = motion.pupils.width
            motion.update(toward: left, elapsed: frame)
            let nextVelocity = (motion.pupils.width - before) / frame
            precondition(index != 0 || nextVelocity > 0, "Brake before changing direction")
            precondition(abs(nextVelocity - velocity) < 0.14, "Pupil velocity must not jump during a reversal")
            velocity = nextVelocity
        }
        precondition(motion.pupils.width < 0, "The pupil must still reach the new side")

        let smallMove = CGSize(width: 0.016, height: 0)
        for rate in [60, 120] {
            var quickResponse = NotchGazeMotion()
            for _ in 0..<(rate / 10) {
                quickResponse.update(toward: smallMove, elapsed: 1 / Double(rate))
            }
            precondition(quickResponse.pupils.width >= smallMove.width / 2,
                         "Small movements should respond within 100 ms on both displays")
        }

        let diagonal = CGSize(width: 0.025, height: -0.029)
        motion = NotchGazeMotion()
        for _ in 0..<8 {
            motion.update(toward: diagonal, elapsed: frame)
        }
        precondition(motion.pupils.width > 0 && motion.pupils.height < 0)
        for _ in 0..<60 {
            motion.update(toward: diagonal, elapsed: frame)
        }
        precondition(motion.pupils == diagonal)

        for _ in 0..<90 {
            motion.update(toward: .zero, elapsed: frame)
        }
        precondition(motion.pupils == .zero, "The pupils must settle at neutral")

        motion = NotchGazeMotion()
        let up = CGSize(width: 0, height: -0.04)
        for _ in 0..<60 {
            motion.update(toward: up, elapsed: frame)
        }
        precondition(motion.pupils == up, "Purely vertical moves must keep the horizontal position centered")

        motion = NotchGazeMotion()
        motion.update(toward: right, elapsed: 1)
        precondition(motion.pupils.width <= 0.00801, "A delayed frame must not jump to the target")
        for _ in 0..<60 {
            motion.update(toward: right, elapsed: frame)
        }
        precondition(motion.pupils == right)

        let rightPointer = NotchGazeMotion.PointerSample(location: CGPoint(x: 250, y: 80), offset: right)
        let fartherRight = NotchGazeMotion.PointerSample(location: CGPoint(x: 265, y: 80), offset: right)
        let leftPointer = NotchGazeMotion.PointerSample(location: CGPoint(x: 50, y: 80), offset: left)
        motion = NotchGazeMotion()
        for tick in 0..<128 {
            motion.update(pointer: rightPointer, at: Double(tick) / 128)
        }
        precondition(motion.pupils == right, "Hold the stopped pointer until the full second has passed")
        motion.update(pointer: rightPointer, at: 1)
        precondition(motion.pupils.width < right.width, "Start returning to neutral at one second")
        for tick in 129...256 {
            motion.update(pointer: rightPointer, at: Double(tick) / 128)
        }
        precondition(motion.pupils == .zero, "Remain neutral while the pointer stays still")
        motion.update(pointer: leftPointer, at: 2 + 1.0 / 128)
        precondition(motion.pupils.width < 0, "Movement must resume tracking on its first sample")
        for tick in 258...300 {
            motion.update(pointer: leftPointer, at: Double(tick) / 128)
        }
        for tick in 301...380 {
            motion.update(pointer: nil, at: Double(tick) / 128)
        }
        precondition(motion.pupils == .zero, "Leaving the panel must allow settling before the one-second hold expires")
        motion.update(pointer: leftPointer, at: 381.0 / 128)
        precondition(motion.pupils.width < 0, "Re-entering at the same point is fresh movement")

        motion = NotchGazeMotion()
        for tick in 0..<96 {
            motion.update(pointer: rightPointer, at: Double(tick) / 128)
        }
        motion.update(pointer: fartherRight, at: 0.75)
        for tick in 97..<224 {
            motion.update(pointer: fartherRight, at: Double(tick) / 128)
        }
        precondition(motion.pupils == right, "Movement within the hold must restart it even if the pupil offset is capped")
        motion.update(pointer: fartherRight, at: 1.75)
        precondition(motion.pupils.width < right.width)
        print("PASS: gaze motion, one-second hold, idle return, resumed tracking, and exit")
    }
}

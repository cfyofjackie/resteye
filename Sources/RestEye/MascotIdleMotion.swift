import SwiftUI

/// Lightweight one-shot idle actions inspired by Disney's 12 principles of animation:
/// - `blink`: Timing & Secondary Action
/// - `wiggle`: Slow In/Out & Arcs (bottom-anchored damped sway)
/// - `hop`: Anticipation, Squash & Stretch
/// - `tilt`: Follow Through & Appeal
enum MascotIdleAction: CaseIterable {
    case blink
    case wiggle
    case hop
    case tilt

    static func random(excluding previous: MascotIdleAction?) -> MascotIdleAction {
        let candidates = allCases.filter { $0 != previous }
        return candidates.randomElement() ?? .wiggle
    }
}

/// Shared animated mascot thumbnail used by both Onboarding and Settings.
///
/// Plays a single staggered intro action on appear so companions visibly feel
/// alive, then plays one random non-repeating visual action whenever hovered.
/// Intentionally performs no haptic feedback on hover.
struct AnimatedMascotThumbnail: View {
    let kind: MascotKind
    let dogInk: DogInk
    let shaded: Bool
    var size: CGSize = CGSize(width: 38, height: 32)
    var introDelay: TimeInterval = 0
    var introAction: MascotIdleAction? = nil
    var playIntroAction: Bool = true
    var ambientStartDelay: TimeInterval = 0
    var hovering: Bool = false
    var hopTrigger: Int = 0
    var wiggleTrigger: Int = 0

    @Environment(\.accessibilityReduceMotion) private var reduced
    @State private var rotation: Double = 0
    @State private var offsetY: CGFloat = 0
    @State private var scaleX: CGFloat = 1
    @State private var scaleY: CGFloat = 1
    @State private var blinking = false
    @State private var lastAction: MascotIdleAction?
    @State private var playedIntro = false
    @State private var animTask: Task<Void, Never>?
    @State private var idleLoopTask: Task<Void, Never>?

    private var baseEyeOpen: CGFloat {
        (kind == .bichon || kind.isDogPack || kind == .golden) ? 1 : 0
    }

    private var currentEyeOpen: CGFloat {
        blinking ? 0 : baseEyeOpen
    }

    var body: some View {
        ChosenMascot(
            kind: kind,
            ink: dogInk,
            shaded: shaded,
            eyeOpen: currentEyeOpen
        )
        .frame(width: size.width, height: size.height)
        .scaleEffect(x: scaleX, y: scaleY, anchor: .bottom)
        .rotationEffect(.degrees(rotation), anchor: .bottom)
        .offset(y: offsetY)
        .onAppear {
            guard !playedIntro else { return }
            playedIntro = true
            if playIntroAction {
                play(introAction ?? .random(excluding: nil), after: introDelay)
            }
            startIdleLoop(initialExtraDelay: max(introDelay, ambientStartDelay))
        }
        .onChange(of: hovering) { isHovering in
            guard isHovering else { return }
            play(MascotIdleAction.random(excluding: lastAction), after: 0)
            startIdleLoop(initialExtraDelay: 0.35)
        }
        .onChange(of: hopTrigger) { _ in
            play(.hop, after: 0)
            startIdleLoop(initialExtraDelay: 0.45)
        }
        .onChange(of: wiggleTrigger) { _ in
            play(.wiggle, after: 0.065)
            startIdleLoop(initialExtraDelay: 0.55)
        }
        .onDisappear {
            animTask?.cancel()
            animTask = nil
            idleLoopTask?.cancel()
            idleLoopTask = nil
        }
    }

    private func startIdleLoop(initialExtraDelay: TimeInterval) {
        idleLoopTask?.cancel()
        idleLoopTask = Task { @MainActor in
            var extra = initialExtraDelay
            while !Task.isCancelled {
                let interval = Double.random(in: 2.0...3.2) + extra
                extra = 0
                let ns = UInt64(interval * 1_000_000_000)
                do { try await Task.sleep(nanoseconds: ns) } catch { return }
                guard !Task.isCancelled else { return }
                play(MascotIdleAction.random(excluding: lastAction), after: 0)
            }
        }
    }

    private func play(_ action: MascotIdleAction, after delay: TimeInterval) {
        animTask?.cancel()
        lastAction = action
        animTask = Task { @MainActor in
            if delay > 0 {
                let ns = UInt64(delay * 1_000_000_000)
                do { try await Task.sleep(nanoseconds: ns) } catch { return }
            }
            guard !Task.isCancelled else { return }
            if reduced {
                await performBlink()
                return
            }
            switch action {
            case .blink:
                await performBlink()
            case .wiggle:
                await performWiggle()
            case .hop:
                await performHop()
            case .tilt:
                await performTilt()
            }
        }
    }

    private func sleep(ms: UInt64) async -> Bool {
        do {
            try await Task.sleep(nanoseconds: ms * 1_000_000)
            return !Task.isCancelled
        } catch {
            return false
        }
    }

    private func performBlink() async {
        // Gentle close-hold-open eye blink.
        withAnimation(.easeIn(duration: 0.08)) { blinking = true }
        guard await sleep(ms: 140) else { blinking = false; return }
        withAnimation(.easeOut(duration: 0.11)) { blinking = false }
        _ = await sleep(ms: 120)
    }

    private func performWiggle() async {
        withAnimation(.easeOut(duration: 0.09)) { rotation = -5.5 }
        guard await sleep(ms: 95) else { resetPose(); return }
        withAnimation(.easeInOut(duration: 0.12)) { rotation = 4.5 }
        guard await sleep(ms: 125) else { resetPose(); return }
        withAnimation(.easeInOut(duration: 0.11)) { rotation = -2.0 }
        guard await sleep(ms: 110) else { resetPose(); return }
        withAnimation(.spring(response: 0.22, dampingFraction: 0.72)) { rotation = 0 }
    }

    private func performHop() async {
        // Anticipation crouch (squash)
        withAnimation(.easeOut(duration: 0.08)) {
            scaleX = 1.07
            scaleY = 0.91
            offsetY = 1
        }
        guard await sleep(ms: 85) else { resetPose(); return }
        // Leap up (stretch)
        withAnimation(.easeOut(duration: 0.15)) {
            scaleX = 0.94
            scaleY = 1.08
            offsetY = -5.5
        }
        guard await sleep(ms: 155) else { resetPose(); return }
        // Landing squash
        withAnimation(.easeIn(duration: 0.11)) {
            scaleX = 1.05
            scaleY = 0.94
            offsetY = 0.5
        }
        guard await sleep(ms: 115) else { resetPose(); return }
        // Settle
        withAnimation(.spring(response: 0.24, dampingFraction: 0.68)) {
            scaleX = 1
            scaleY = 1
            offsetY = 0
        }
    }

    private func performTilt() async {
        withAnimation(.easeOut(duration: 0.16)) {
            rotation = 7
            offsetY = -1
        }
        guard await sleep(ms: 140) else { resetPose(); return }
        withAnimation(.easeIn(duration: 0.08)) { blinking = true }
        guard await sleep(ms: 140) else { resetPose(); return }
        withAnimation(.easeOut(duration: 0.10)) { blinking = false }
        guard await sleep(ms: 140) else { resetPose(); return }
        withAnimation(.spring(response: 0.28, dampingFraction: 0.76)) {
            rotation = 0
            offsetY = 0
        }
    }

    private func resetPose() {
        rotation = 0
        offsetY = 0
        scaleX = 1
        scaleY = 1
        blinking = false
    }
}

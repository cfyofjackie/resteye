import SwiftUI

private struct MascotStageLayout: Equatable {
    var x: CGFloat = 0
    var y: CGFloat = 41
    var size: CGFloat = 78
    var window = false
    var arrow = false
}

private struct MascotMotionRequest: Equatable {
    var cue: MascotCue
    var reduced: Bool
}

// This view stays mounted across all content phases. The actor changes its pose
// and placement without being replaced by a freshly initialized character.
struct MascotStage: View {
    static let companionViewportHeight: CGFloat = 132

    @ObservedObject var playback: NotchPlayback
    @ObservedObject var motion: MascotMotion
    let shaded: Bool
    let width: CGFloat
    var mascot: MascotKind = .cat
    var dogInk: DogInk = .monochrome
    @Environment(\.accessibilityReduceMotion) private var reduced

    private var visualScale: CGFloat {
        switch mascot {
        case .golden: return 1.17
        case .beagleConcept: return 1.20
        default: return 1
        }
    }

    private var cue: MascotCue {
        if playback.sleeping { return .sleeping }
        if playback.blinkPrompt { return .blinking }
        if !playback.restMode { return .greeting }
        switch playback.session.phase {
        case .invitation, .preparing: return .preparing
        case .lookingAway: return .lookingAway
        case .closedEyes: return .closedEyes
        case .awayFromScreen: return .stretching
        case .blinking: return .blinking
        case .finished: return .finished
        }
    }

    private var layout: MascotStageLayout {
        if playback.blinkPrompt { return .init(y: 25, size: 60) }
        if !playback.restMode {
            return playback.showsShortcuts ? .init(y: 26, size: 60) : .init(y: 62, size: 108)
        }
        switch playback.session.phase {
        case .preparing: return .init(x: 48, y: 76.5, size: 46)
        case .invitation, .lookingAway: return .init(x: 49, y: 56, size: 60, window: true)
        case .closedEyes: return .init(size: 84)
        case .awayFromScreen: return .init(arrow: true)
        case .blinking: return .init(size: 70)
        case .finished: return .init()
        }
    }

    private var accessibilityDescription: String {
        switch cue {
        case .closedEyes, .sleeping: return "\(mascot.title)轻轻闭眼"
        case .stretching: return "\(mascot.title)舒展一下，邀请你离开屏幕"
        case .blinking: return "\(mascot.title)示范轻柔眨眼"
        case .lookingAway: return "\(mascot.title)望向远处"
        case .finished: return "\(mascot.title)睁眼，轻轻点头"
        case .greeting, .preparing: return "\(mascot.title)陪你休息"
        }
    }

    var body: some View {
        let layout = layout
        let pose = motion.pose
        ZStack(alignment: .topLeading) {
            RoundedRectangle(cornerRadius: 12).fill(Color(red: 0.66, green: 0.82, blue: 0.87))
                .frame(width: 116, height: 66)
                .overlay(alignment: .topTrailing) {
                    Circle().fill(Color(red: 1, green: 0.91, blue: 0.58))
                        .frame(width: 15, height: 15).padding(10)
                }
                .overlay { Rectangle().fill(.white.opacity(0.8)).frame(width: 3) }
                .overlay { Rectangle().fill(.white.opacity(0.8)).frame(height: 3) }
                .overlay { RoundedRectangle(cornerRadius: 12).stroke(.white.opacity(0.7), lineWidth: 3) }
                .position(x: width / 2 - 14, y: 41)
                .opacity(layout.window ? 1 : 0)
                .animation(reduced ? nil : .easeInOut(duration: 0.24), value: layout.window)

            Image(systemName: "arrow.up.right")
                .font(.system(size: 22, weight: .light)).foregroundStyle(.white.opacity(0.6))
                .position(x: width / 2 + 61, y: 41)
                .opacity(layout.arrow ? 1 : 0)
                .animation(reduced ? nil : .easeInOut(duration: 0.24), value: layout.arrow)

            ChosenMascot(kind: mascot, ink: dogInk, shaded: shaded, eyeOpen: pose.eyeOpen, gaze: pose.gaze, smile: pose.smile, forceDarkSurface: true)
                // Keep the drawing's GeometryReader and every facial layer at a
                // constant size. Move/scale the composed actor, never its bounds.
                .frame(width: 84, height: 70)
                .compositingGroup()
                .scaleEffect(x: layout.size / 84 * pose.scaleX * visualScale, y: layout.size / 84 * pose.scaleY * visualScale)
                .rotationEffect(.degrees(pose.tilt))
                .position(x: width / 2 + layout.x, y: layout.y + pose.lift * layout.size / 78)
                .animation(reduced ? nil : .easeInOut(duration: 0.34), value: layout)
        }
        // A constant viewport also prevents the preparation canvas (164pt) from
        // clipping the moving actor when the next phase has an 82pt placeholder.
        .frame(width: width, height: 164, alignment: .top)
        .clipped()
        .mask(alignment: .top) {
            Rectangle().frame(height: stageMaskHeight)
        }
        .accessibilityElement(children: .ignore)
        .accessibilityLabel(accessibilityDescription)
        .task(id: MascotMotionRequest(cue: cue, reduced: reduced)) {
            await motion.play(cue, reduced: reduced)
        }
    }

    private var stageMaskHeight: CGFloat {
        if playback.blinkPrompt { return 50 }
        if playback.restMode { return 164 }
        return playback.showsShortcuts ? 52 : Self.companionViewportHeight
    }
}

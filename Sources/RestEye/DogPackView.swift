import AppKit
import SwiftUI

private struct DogEyeLayout {
    let lx: CGFloat
    let rx: CGFloat
    let y: CGFloat
    let ew: CGFloat
    let eh: CGFloat
}

private enum DogPackAssets {
    private static var cache: [String: NSImage] = [:]

    static func image(named name: String) -> NSImage? {
        if let hit = cache[name] { return hit }
        let mainCandidates: [URL?] = [
            Bundle.main.url(forResource: name, withExtension: "png", subdirectory: "Resources/Mascots"),
            Bundle.main.url(forResource: name, withExtension: "png", subdirectory: "Mascots"),
            Bundle.main.resourceURL?.appendingPathComponent("RestEye_RestEye.bundle/Contents/Resources/Resources/Mascots/\(name).png"),
            Bundle.main.resourceURL?.appendingPathComponent("RestEye_RestEye.bundle/Resources/Mascots/\(name).png")
        ]
        for url in mainCandidates.compactMap({ $0 }) {
            if let img = NSImage(contentsOf: url) {
                cache[name] = img
                return img
            }
        }
        // Only touch SwiftPM's Bundle.module (which traps if the resource bundle is missing)
        // when the image was not already found inside the packaged .app bundle.
        let moduleCandidates: [URL?] = [
            Bundle.module.url(forResource: name, withExtension: "png", subdirectory: "Resources/Mascots"),
            Bundle.module.url(forResource: name, withExtension: "png", subdirectory: "Mascots")
        ]
        for url in moduleCandidates.compactMap({ $0 }) {
            if let img = NSImage(contentsOf: url) {
                cache[name] = img
                return img
            }
        }
        return nil
    }
}

private struct PositionedClosedEyes: Shape {
    let lx: CGFloat
    let rx: CGFloat
    let y: CGFloat
    let span: CGFloat
    var smile: CGFloat = 1

    var animatableData: CGFloat {
        get { smile }
        set { smile = newValue }
    }

    func path(in r: CGRect) -> Path {
        func pt(_ x: CGFloat, _ y: CGFloat) -> CGPoint {
            CGPoint(x: r.minX + x * r.width, y: r.minY + y * r.height)
        }
        var p = Path()
        let half = span * 0.5
        for cx in [lx, rx] {
            let yBase = y + 0.025
            p.move(to: pt(cx - half, yBase))
            p.addCurve(
                to: pt(cx + half, yBase),
                control1: pt(cx - half * 0.55, yBase - 0.105 * smile),
                control2: pt(cx + half * 0.55, yBase - 0.105 * smile)
            )
        }
        return p
    }
}

// Renders the original high-res dog artwork as a crisp base layer while overlaying
// Rest Eye's live animated eyes (pupil tracking, blinking, and happy smiling arcs).
struct DogPackView: View, Animatable {
    let kind: MascotKind
    var eyeOpen: CGFloat = 1
    var gaze: CGFloat = 0
    var smile: CGFloat = 1
    var pointerOffset: CGSize?

    var animatableData: AnimatablePair<CGFloat, AnimatablePair<CGFloat, CGFloat>> {
        get { .init(eyeOpen, .init(gaze, smile)) }
        set { eyeOpen = newValue.first; gaze = newValue.second.first; smile = newValue.second.second }
    }

    private let ink = Color(red: 0.11, green: 0.11, blue: 0.09)

    private var eyeLayout: DogEyeLayout {
        switch kind {
        case .corgi:        return DogEyeLayout(lx: 0.365, rx: 0.632, y: 0.590, ew: 0.164, eh: 0.252)
        case .husky:        return DogEyeLayout(lx: 0.367, rx: 0.630, y: 0.588, ew: 0.164, eh: 0.252)
        case .frenchie:     return DogEyeLayout(lx: 0.370, rx: 0.627, y: 0.594, ew: 0.164, eh: 0.252)
        case .poodle:       return DogEyeLayout(lx: 0.382, rx: 0.614, y: 0.570, ew: 0.164, eh: 0.252)
        case .akita:        return DogEyeLayout(lx: 0.364, rx: 0.633, y: 0.581, ew: 0.164, eh: 0.252)
        case .pug:          return DogEyeLayout(lx: 0.368, rx: 0.628, y: 0.520, ew: 0.176, eh: 0.260)
        case .dalmatian:    return DogEyeLayout(lx: 0.362, rx: 0.632, y: 0.556, ew: 0.160, eh: 0.248)
        case .borderCollie: return DogEyeLayout(lx: 0.378, rx: 0.618, y: 0.543, ew: 0.168, eh: 0.264)
        case .elephant:     return DogEyeLayout(lx: 0.378, rx: 0.621, y: 0.513, ew: 0.144, eh: 0.236)
        case .redPanda:     return DogEyeLayout(lx: 0.348, rx: 0.649, y: 0.550, ew: 0.156, eh: 0.244)
        case .fox:          return DogEyeLayout(lx: 0.360, rx: 0.638, y: 0.580, ew: 0.156, eh: 0.244)
        case .chick:        return DogEyeLayout(lx: 0.358, rx: 0.639, y: 0.579, ew: 0.160, eh: 0.252)
        case .koala:        return DogEyeLayout(lx: 0.372, rx: 0.624, y: 0.559, ew: 0.140, eh: 0.232)
        case .giantPanda:   return DogEyeLayout(lx: 0.354, rx: 0.641, y: 0.562, ew: 0.136, eh: 0.212)
        case .deer:         return DogEyeLayout(lx: 0.359, rx: 0.638, y: 0.615, ew: 0.152, eh: 0.244)
        case .tiger:        return DogEyeLayout(lx: 0.350, rx: 0.647, y: 0.525, ew: 0.156, eh: 0.244)
        case .lion:         return DogEyeLayout(lx: 0.375, rx: 0.625, y: 0.519, ew: 0.156, eh: 0.244)
        default:            return DogEyeLayout(lx: 0.365, rx: 0.635, y: 0.550, ew: 0.170, eh: 0.240)
        }
    }

    var body: some View {
        GeometryReader { geo in
            let w = geo.size.width, h = geo.size.height
            let layout = eyeLayout
            let closedEyeColor: Color = (kind == .borderCollie || kind == .giantPanda) ? Color(red: 0.96, green: 0.96, blue: 0.96) : ink

            ZStack {
                if let img = DogPackAssets.image(named: kind.rawValue) {
                    Image(nsImage: img)
                        .resizable()
                        .interpolation(.high)
                        .frame(width: w, height: h)
                }

                PositionedClosedEyes(lx: layout.lx, rx: layout.rx, y: layout.y, span: layout.ew, smile: smile)
                    .stroke(closedEyeColor, style: StrokeStyle(lineWidth: max(1.5, w * 0.032), lineCap: .round))
                    .opacity(Double(1 - min(1, max(0, (eyeOpen - 0.06) / 0.08))))

                ForEach([layout.lx, layout.rx], id: \.self) { x in
                    ZStack {
                        Ellipse().fill(.white)
                        MascotPupil(color: ink, mascotSize: geo.size, gaze: gaze, pointerOffset: pointerOffset)
                    }
                    .frame(width: w * layout.ew, height: h * layout.eh)
                    .clipShape(CatEyeOpening(openness: eyeOpen, smile: smile))
                    .opacity(Double(min(1, max(0, (eyeOpen - 0.06) / 0.08))))
                    .position(x: w * x, y: h * layout.y)
                }
            }
        }
        .aspectRatio(1.2, contentMode: .fit)
    }
}

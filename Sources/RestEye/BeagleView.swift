import SwiftUI

// The beagle uses the same geometry as the approved beta candidate.
private struct BeagleEar: Shape {
    let right: Bool
    func path(in r: CGRect) -> Path {
        func pt(_ x: CGFloat, _ y: CGFloat) -> CGPoint {
            CGPoint(x: r.minX + (right ? 1 - x : x) * r.width, y: r.minY + y * r.height)
        }
        var p = Path()
        p.move(to: pt(0.32, 0.23))
        p.addCurve(to: pt(0.07, 0.59), control1: pt(0.20, 0.18), control2: pt(0.11, 0.40))
        p.addCurve(to: pt(0.10, 0.81), control1: pt(0.02, 0.71), control2: pt(0.04, 0.78))
        p.addCurve(to: pt(0.28, 0.80), control1: pt(0.17, 0.91), control2: pt(0.26, 0.87))
        p.addCurve(to: pt(0.32, 0.23), control1: pt(0.34, 0.63), control2: pt(0.34, 0.38))
        p.closeSubpath()
        return p
    }
}

private struct BeagleHead: Shape {
    func path(in r: CGRect) -> Path {
        func pt(_ x: CGFloat, _ y: CGFloat) -> CGPoint { CGPoint(x: r.minX + x * r.width, y: r.minY + y * r.height) }
        let side: CGFloat = 0.22
        var p = Path()
        p.move(to: pt(0.50, 0.18))
        p.addCurve(to: pt(1 - side, 0.62), control1: pt(0.70, 0.18), control2: pt(1 - side, 0.35))
        p.addCurve(to: pt(0.50, 0.86), control1: pt(1 - side, 0.80), control2: pt(0.68, 0.86))
        p.addCurve(to: pt(side, 0.62), control1: pt(0.32, 0.86), control2: pt(side, 0.80))
        p.addCurve(to: pt(0.50, 0.18), control1: pt(side, 0.35), control2: pt(0.30, 0.18))
        p.closeSubpath()
        return p
    }
}

private struct BeagleBlaze: Shape {
    func path(in r: CGRect) -> Path {
        func pt(_ x: CGFloat, _ y: CGFloat) -> CGPoint { CGPoint(x: r.minX + x * r.width, y: r.minY + y * r.height) }
        var p = Path()
        p.move(to: pt(0.45, 0.15))
        p.addLine(to: pt(0.55, 0.15))
        p.addCurve(to: pt(0.60, 0.64), control1: pt(0.54, 0.40), control2: pt(0.54, 0.57))
        p.addCurve(to: pt(0.82, 0.79), control1: pt(0.67, 0.70), control2: pt(0.77, 0.69))
        p.addLine(to: pt(0.82, 0.94))
        p.addLine(to: pt(0.18, 0.94))
        p.addLine(to: pt(0.18, 0.79))
        p.addCurve(to: pt(0.40, 0.64), control1: pt(0.23, 0.69), control2: pt(0.33, 0.70))
        p.addCurve(to: pt(0.45, 0.15), control1: pt(0.46, 0.57), control2: pt(0.46, 0.40))
        p.closeSubpath()
        return p
    }
}

struct BeagleView: View, Animatable {
    var eyeOpen: CGFloat = 1
    var gaze: CGFloat = 0
    var smile: CGFloat = 1
    var pointerOffset: CGSize?
    var animatableData: AnimatablePair<CGFloat, AnimatablePair<CGFloat, CGFloat>> {
        get { .init(eyeOpen, .init(gaze, smile)) }
        set { eyeOpen = newValue.first; gaze = newValue.second.first; smile = newValue.second.second }
    }
    var body: some View {
        GeometryReader { geo in
            let w = geo.size.width, h = geo.size.height
            let ink = Color(red: 0.13, green: 0.10, blue: 0.08)
            let coat = Color(red: 0.87, green: 0.62, blue: 0.38)
            let ear = Color(red: 0.74, green: 0.45, blue: 0.25)
            let stroke = StrokeStyle(lineWidth: max(1.2, w * 0.035), lineCap: .round, lineJoin: .round)
            ZStack {
                ForEach([false, true], id: \.self) { right in
                    BeagleEar(right: right).fill(ear)
                    BeagleEar(right: right).stroke(ink, style: stroke)
                }
                BeagleHead().fill(coat)
                BeagleBlaze().fill(Color(red: 1, green: 0.97, blue: 0.93)).clipShape(BeagleHead())
                BeagleHead().stroke(ink, style: stroke)
                Face(showsWhiskers: false, smile: smile)
                    .stroke(ink, style: StrokeStyle(lineWidth: max(1.5, w * 0.032), lineCap: .round))
                    .opacity(Double(1 - min(1, max(0, (eyeOpen - 0.06) / 0.08))))
                ForEach([0.365, 0.635], id: \.self) { x in
                    ZStack {
                        Ellipse().fill(.white)
                        MascotPupil(color: ink, mascotSize: geo.size, gaze: gaze, pointerOffset: pointerOffset)
                    }
                    .frame(width: w * 0.17, height: h * 0.24)
                    .clipShape(CatEyeOpening(openness: eyeOpen, smile: smile))
                    .opacity(Double(min(1, max(0, (eyeOpen - 0.06) / 0.08))))
                    .position(x: w * x, y: h * 0.55)
                }
                Ellipse().fill(ink).frame(width: w * 0.105, height: h * 0.08)
                    .position(x: w * 0.50, y: h * 0.70)
            }
        }.aspectRatio(1.2, contentMode: .fit)
    }
}

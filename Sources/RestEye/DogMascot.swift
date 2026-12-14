import SwiftUI

// The same outline is used at every size. It is an independent drawing based on
// the selected concepts; the eye animation follows the existing motion intent.
struct DogOutline: Shape {
    let kind: MascotKind
    var includeEarDetails = true
    func path(in r: CGRect) -> Path {
        func pt(_ x: CGFloat, _ y: CGFloat) -> CGPoint { CGPoint(x: r.minX + x * r.width, y: r.minY + y * r.height) }
        var p = Path()
        if kind == .golden {
            p.move(to: pt(0.50, 0.18))
            p.addCurve(to: pt(0.82, 0.28), control1: pt(0.65, 0.10), control2: pt(0.72, 0.16))
            p.addCurve(to: pt(0.91, 0.66), control1: pt(1.04, 0.39), control2: pt(0.96, 0.57))
            p.addCurve(to: pt(0.79, 0.69), control1: pt(0.87, 0.76), control2: pt(0.83, 0.72))
            p.addCurve(to: pt(0.50, 0.90), control1: pt(0.78, 0.84), control2: pt(0.68, 0.90))
            p.addCurve(to: pt(0.21, 0.69), control1: pt(0.32, 0.90), control2: pt(0.22, 0.84))
            p.addCurve(to: pt(0.09, 0.66), control1: pt(0.17, 0.72), control2: pt(0.13, 0.76))
            p.addCurve(to: pt(0.18, 0.28), control1: pt(0.04, 0.57), control2: pt(-0.04, 0.39))
            p.addCurve(to: pt(0.50, 0.18), control1: pt(0.28, 0.16), control2: pt(0.35, 0.10))
            p.closeSubpath()
            if includeEarDetails {
                p.move(to: pt(0.21, 0.69)); p.addCurve(to: pt(0.25, 0.40), control1: pt(0.22, 0.57), control2: pt(0.22, 0.45))
                p.move(to: pt(0.79, 0.69)); p.addCurve(to: pt(0.75, 0.40), control1: pt(0.78, 0.57), control2: pt(0.78, 0.45))
            }
        } else {
            p.move(to: pt(0.50, 0.13))
            p.addCurve(to: pt(0.81, 0.29), control1: pt(0.62, 0.07), control2: pt(0.75, 0.17))
            p.addCurve(to: pt(0.91, 0.60), control1: pt(0.94, 0.35), control2: pt(0.98, 0.47))
            p.addCurve(to: pt(0.80, 0.69), control1: pt(0.93, 0.69), control2: pt(0.86, 0.74))
            p.addCurve(to: pt(0.50, 0.89), control1: pt(0.76, 0.85), control2: pt(0.62, 0.93))
            p.addCurve(to: pt(0.20, 0.69), control1: pt(0.38, 0.93), control2: pt(0.24, 0.85))
            p.addCurve(to: pt(0.09, 0.60), control1: pt(0.14, 0.74), control2: pt(0.07, 0.69))
            p.addCurve(to: pt(0.19, 0.29), control1: pt(0.02, 0.47), control2: pt(0.06, 0.35))
            p.addCurve(to: pt(0.50, 0.13), control1: pt(0.25, 0.17), control2: pt(0.38, 0.07))
            p.closeSubpath()
        }
        return p
    }
}

struct DogView: View, Animatable {
    var kind: MascotKind
    var color: Color
    var yellowFill = false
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
            ZStack {
                if yellowFill {
                    DogOutline(kind: kind, includeEarDetails: false)
                        .fill(Color(red: 1, green: 0.88, blue: 0.02))
                }
                DogOutline(kind: kind).stroke(color, style: StrokeStyle(lineWidth: max(1.2, w * 0.042), lineCap: .round, lineJoin: .round))
                if kind == .golden {
                    Face(showsWhiskers: false, smile: smile)
                        .stroke(color, style: StrokeStyle(lineWidth: max(1.5, w * 0.032), lineCap: .round))
                        .opacity(Double(1 - min(1, max(0, (eyeOpen - 0.06) / 0.08))))
                    ForEach([0.365, 0.635], id: \.self) { x in
                        ZStack {
                            Ellipse().fill(.white)
                            MascotPupil(color: Color(white: 0.1), mascotSize: geo.size,
                                        gaze: gaze, pointerOffset: pointerOffset)
                        }
                        .frame(width: w * 0.17, height: h * 0.24)
                        .clipShape(CatEyeOpening(openness: eyeOpen, smile: smile))
                        .opacity(Double(min(1, max(0, (eyeOpen - 0.06) / 0.08))))
                        .position(x: w * x, y: h * 0.55)
                    }
                } else {
                    ForEach([0.36, 0.64], id: \.self) { x in
                        Capsule().fill(color)
                            .frame(width: w * 0.085, height: max(w * 0.025, h * 0.12 * max(0, min(1, eyeOpen))))
                            .position(x: w * (x + gaze + (pointerOffset?.width ?? 0)),
                                      y: h * (0.54 + (pointerOffset?.height ?? 0)))
                    }
                }
                Ellipse().fill(color).frame(width: w * 0.12, height: h * 0.10).position(x: w * 0.50, y: h * 0.69)
            }
        }.aspectRatio(1.2, contentMode: .fit)
    }
}

struct ChosenMascot: View {
    let kind: MascotKind
    let ink: DogInk
    let shaded: Bool
    var eyeOpen: CGFloat = 0
    var gaze: CGFloat = 0
    var smile: CGFloat = 1
    var forceDarkSurface = false
    var pointerOffset: CGSize?
    @Environment(\.colorScheme) private var colorScheme
    private var dogColor: Color {
        if ink == .color { return Color(red: 0.12, green: 0.11, blue: 0.09) }
        return forceDarkSurface || colorScheme == .dark ? .white : .black
    }
    var body: some View {
        if kind == .cat { CatView(shaded: shaded, eyeOpen: eyeOpen, gaze: gaze, smile: smile, pointerOffset: pointerOffset) }
        else if kind == .beagleConcept { BeagleView(eyeOpen: eyeOpen, gaze: gaze, smile: smile, pointerOffset: pointerOffset) }
        else if kind.isDogPack { DogPackView(kind: kind, eyeOpen: eyeOpen, gaze: gaze, smile: smile, pointerOffset: pointerOffset) }
        else { DogView(kind: kind, color: dogColor, yellowFill: ink == .color, eyeOpen: eyeOpen, gaze: gaze, smile: smile, pointerOffset: pointerOffset) }
    }
}

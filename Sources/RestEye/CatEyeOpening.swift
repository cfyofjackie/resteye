import SwiftUI

// Eyelids reveal a round pupil instead of squashing the whole eyeball.
struct CatEyeOpening: Shape {
    var openness: CGFloat
    var smile: CGFloat
    var animatableData: AnimatablePair<CGFloat, CGFloat> {
        get { .init(openness, smile) }
        set { openness = newValue.first; smile = newValue.second }
    }
    func path(in r: CGRect) -> Path {
        let open = min(1, max(0, openness))
        let baseline: CGFloat = 0.625
        let curve = baseline - 0.4583 * smile
        func pt(_ x: CGFloat, _ y: CGFloat) -> CGPoint {
            CGPoint(x: r.minX + x * r.width, y: r.minY + y * r.height)
        }
        let top = baseline * (1 - open)
        let topControl = curve * (1 - open)
        let bottom = open + baseline * (1 - open)
        let bottomControl = open + curve * (1 - open)
        var path = Path()
        path.move(to: pt(0, top))
        path.addCurve(to: pt(1, top), control1: pt(0.235, topControl), control2: pt(0.765, topControl))
        path.addLine(to: pt(1, bottom))
        path.addCurve(to: pt(0, bottom), control1: pt(0.765, bottomControl), control2: pt(0.235, bottomControl))
        path.closeSubpath()
        return path
    }
}

import SwiftUI

struct MascotPupil: View {
    let color: Color
    let mascotSize: CGSize
    let gaze: CGFloat
    let pointerOffset: CGSize?

    var body: some View {
        let width = mascotSize.width * 0.075
        let height = mascotSize.height * 0.13

        if let pointerOffset {
            // Move the ellipse inside its eye canvas to preserve fractional-pixel coverage.
            Canvas { context, size in
                let x = (size.width - width) / 2 + pointerOffset.width * mascotSize.width
                let y = (size.height - height) / 2 + pointerOffset.height * mascotSize.height
                let pupil = Path(ellipseIn: CGRect(x: x, y: y, width: width, height: height))
                context.fill(pupil, with: .color(color))
            }
        } else {
            Ellipse().fill(color)
                .frame(width: width, height: height)
                .offset(x: gaze * mascotSize.width)
        }
    }
}

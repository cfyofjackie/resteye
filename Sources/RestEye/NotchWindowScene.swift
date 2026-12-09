import SwiftUI

enum NotchWindowPeriod: Equatable {
    case day, sunset, night

    static func forHour(_ hour: Int) -> NotchWindowPeriod {
        switch hour {
        case 6..<17: return .day
        case 17..<20: return .sunset
        default: return .night
        }
    }

    static var current: NotchWindowPeriod {
        forHour(Calendar.current.component(.hour, from: Date()))
    }
}

private struct DistantMountainLayer: Shape {
    let crestA: CGFloat
    let valley: CGFloat
    let crestB: CGFloat
    let base: CGFloat

    func path(in r: CGRect) -> Path {
        func pt(_ x: CGFloat, _ y: CGFloat) -> CGPoint {
            CGPoint(x: r.minX + x * r.width, y: r.minY + y * r.height)
        }
        var p = Path()
        p.move(to: pt(0, base))
        p.addCurve(to: pt(0.38, crestA), control1: pt(0.12, base - 0.10), control2: pt(0.24, crestA))
        p.addCurve(to: pt(0.68, valley), control1: pt(0.50, crestA), control2: pt(0.57, valley))
        p.addCurve(to: pt(1.0, crestB), control1: pt(0.80, valley), control2: pt(0.90, crestB - 0.04))
        p.addLine(to: pt(1.0, 1.0))
        p.addLine(to: pt(0.0, 1.0))
        p.closeSubpath()
        return p
    }
}

struct NotchWindowScene: View {
    let active: Bool
    let reduced: Bool
    var period: NotchWindowPeriod = .current

    var body: some View {
        if active && !reduced {
            TimelineView(.animation(minimumInterval: 1.0 / 30)) { context in
                scene(phase: context.date.timeIntervalSinceReferenceDate)
            }
        } else {
            scene(phase: 0)
        }
    }

    private func scene(phase: TimeInterval) -> some View {
        let shape = RoundedRectangle(cornerRadius: 13, style: .continuous)
        return ZStack {
            LinearGradient(colors: skyColors, startPoint: .top, endPoint: .bottom)

            celestialLayer(phase: phase)

            if period != .night {
                cloudLayer(phase: phase)
            }

            DistantMountainLayer(crestA: 0.62, valley: 0.74, crestB: 0.68, base: 0.80)
                .fill(farMountainColor)
            DistantMountainLayer(crestA: 0.76, valley: 0.85, crestB: 0.79, base: 0.90)
                .fill(nearMountainColor)

            // Subtle atmospheric mist along the lower edge for depth.
            LinearGradient(
                colors: [.clear, mistColor.opacity(0.22)],
                startPoint: .center,
                endPoint: .bottom
            )
        }
        .frame(width: 118, height: 66)
        .clipShape(shape)
        .overlay {
            shape.stroke(
                LinearGradient(
                    colors: [.white.opacity(period == .night ? 0.28 : 0.44), .white.opacity(0.12)],
                    startPoint: .topLeading,
                    endPoint: .bottomTrailing
                ),
                lineWidth: 1.5
            )
        }
    }

    @ViewBuilder
    private func celestialLayer(phase: TimeInterval) -> some View {
        let pulse = 0.5 + 0.5 * sin(phase * 1.1)
        switch period {
        case .day:
            ZStack {
                Circle()
                    .fill(RadialGradient(
                        colors: [Color(red: 1.0, green: 0.95, blue: 0.78).opacity(0.45 + 0.15 * pulse), .clear],
                        center: .center, startRadius: 2, endRadius: 17
                    ))
                    .frame(width: 34, height: 34)
                Circle()
                    .fill(Color(red: 1.0, green: 0.96, blue: 0.84))
                    .frame(width: 11, height: 11)
            }
            .position(x: 92, y: 18)

        case .sunset:
            ZStack {
                Circle()
                    .fill(RadialGradient(
                        colors: [Color(red: 1.0, green: 0.85, blue: 0.66).opacity(0.55 + 0.14 * pulse), .clear],
                        center: .center, startRadius: 3, endRadius: 20
                    ))
                    .frame(width: 40, height: 40)
                Circle()
                    .fill(Color(red: 1.0, green: 0.91, blue: 0.76))
                    .frame(width: 13, height: 13)
            }
            .position(x: 46, y: 38)

        case .night:
            ZStack {
                ForEach(Array(Self.stars.enumerated()), id: \.offset) { index, star in
                    let twinkle = 0.42 + 0.52 * (0.5 + 0.5 * sin(phase * star.speed + Double(index) * 1.4))
                    Circle()
                        .fill(Color.white.opacity(twinkle))
                        .frame(width: star.size, height: star.size)
                        .position(x: star.x, y: star.y)
                }
                ZStack {
                    Circle()
                        .fill(RadialGradient(
                            colors: [Color(red: 0.96, green: 0.91, blue: 0.74).opacity(0.24), .clear],
                            center: .center, startRadius: 2, endRadius: 16
                        ))
                        .frame(width: 32, height: 32)
                    Circle()
                        .fill(Color(red: 0.96, green: 0.91, blue: 0.74))
                        .frame(width: 12, height: 12)
                        .overlay {
                            Circle()
                                .fill(Color(red: 0.10, green: 0.16, blue: 0.29))
                                .frame(width: 10.5, height: 10.5)
                                .offset(x: 3.4, y: -1.6)
                        }
                        .compositingGroup()
                }
                .position(x: 91, y: 18)
            }
        }
    }

    private func cloudLayer(phase: TimeInterval) -> some View {
        let driftA = sin(phase * 0.38) * 7
        let driftB = cos(phase * 0.28) * 6
        let tint = period == .sunset
            ? Color(red: 1.0, green: 0.89, blue: 0.79)
            : Color.white
        return ZStack {
            ZStack {
                Capsule().fill(tint.opacity(period == .sunset ? 0.42 : 0.78))
                    .frame(width: 24, height: 7.5)
                Capsule().fill(tint.opacity(period == .sunset ? 0.36 : 0.70))
                    .frame(width: 14, height: 7)
                    .offset(x: 5, y: -2.2)
            }
            .position(x: 34 + driftA, y: 19)

            Capsule()
                .fill(tint.opacity(period == .sunset ? 0.32 : 0.54))
                .frame(width: 19, height: 5.5)
                .position(x: 74 + driftB, y: 27)
        }
    }

    private var skyColors: [Color] {
        switch period {
        case .day:
            return [
                Color(red: 0.36, green: 0.62, blue: 0.77),
                Color(red: 0.66, green: 0.82, blue: 0.90),
                Color(red: 0.86, green: 0.91, blue: 0.89)
            ]
        case .sunset:
            return [
                Color(red: 0.30, green: 0.33, blue: 0.48),
                Color(red: 0.76, green: 0.49, blue: 0.49),
                Color(red: 0.91, green: 0.72, blue: 0.54)
            ]
        case .night:
            return [
                Color(red: 0.06, green: 0.10, blue: 0.18),
                Color(red: 0.11, green: 0.16, blue: 0.29),
                Color(red: 0.16, green: 0.24, blue: 0.39)
            ]
        }
    }

    private var farMountainColor: Color {
        switch period {
        case .day: return Color(red: 0.48, green: 0.64, blue: 0.59)
        case .sunset: return Color(red: 0.36, green: 0.32, blue: 0.44)
        case .night: return Color(red: 0.11, green: 0.15, blue: 0.25)
        }
    }

    private var nearMountainColor: Color {
        switch period {
        case .day: return Color(red: 0.32, green: 0.48, blue: 0.43)
        case .sunset: return Color(red: 0.23, green: 0.21, blue: 0.31)
        case .night: return Color(red: 0.07, green: 0.11, blue: 0.18)
        }
    }

    private var mistColor: Color {
        switch period {
        case .day: return Color(red: 0.88, green: 0.94, blue: 0.92)
        case .sunset: return Color(red: 0.95, green: 0.76, blue: 0.62)
        case .night: return Color(red: 0.22, green: 0.31, blue: 0.49)
        }
    }

    private static let stars: [(x: CGFloat, y: CGFloat, size: CGFloat, speed: Double)] = [
        (22, 13, 1.8, 1.4),
        (42, 22, 1.4, 1.9),
        (58, 11, 2.0, 1.2),
        (71, 24, 1.3, 2.2),
        (31, 31, 1.2, 1.7)
    ]
}

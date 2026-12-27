import AppKit
import SwiftUI

/// Standalone notch cutout geometry and open/close motion helpers.
///
/// Extracted from `NotchExperiment.swift` so future fixes for the known
/// idle notch corner hook and close-tail stutter can iterate here without
/// touching presentation state, timers, gaze tracking, or menus.
///
/// Behavior intentionally matches `main` (`v0.3.2`) exactly.
struct NotchSurface: Shape {
    var topRadius: CGFloat
    var bottomRadius: CGFloat
    var floating = false

    var animatableData: AnimatablePair<CGFloat, CGFloat> {
        get { .init(topRadius, bottomRadius) }
        set { topRadius = newValue.first; bottomRadius = newValue.second }
    }

    func path(in r: CGRect) -> Path {
        if floating { return RoundedRectangle(cornerRadius: 18).path(in: r) }
        let top = max(0, min(topRadius, r.width / 4, r.height / 3))
        let bottom = max(0, min(bottomRadius, (r.width - 2 * top) / 2, r.height - top))
        var p = Path()
        p.move(to: CGPoint(x: r.minX, y: r.minY))
        p.addQuadCurve(to: CGPoint(x: r.minX + top, y: r.minY + top), control: CGPoint(x: r.minX + top, y: r.minY))
        p.addLine(to: CGPoint(x: r.minX + top, y: r.maxY - bottom))
        p.addQuadCurve(to: CGPoint(x: r.minX + top + bottom, y: r.maxY), control: CGPoint(x: r.minX + top, y: r.maxY))
        p.addLine(to: CGPoint(x: r.maxX - top - bottom, y: r.maxY))
        p.addQuadCurve(to: CGPoint(x: r.maxX - top, y: r.maxY - bottom), control: CGPoint(x: r.maxX - top, y: r.maxY))
        p.addLine(to: CGPoint(x: r.maxX - top, y: r.minY + top))
        p.addQuadCurve(to: CGPoint(x: r.maxX, y: r.minY), control: CGPoint(x: r.maxX - top, y: r.minY))
        p.closeSubpath()
        return p
    }
}

struct NotchMetrics {
    static let bodyWidth: CGFloat = 264
    static let bodyIdleHeight: CGFloat = 164
    static let bodyBlinkHeight: CGFloat = 154
    static let bodyUpdateHeight: CGFloat = 168
    static let bodyRestHeight: CGFloat = 194

    let width: CGFloat
    let height: CGFloat
    var closedWidth: CGFloat { width + 12 } // Room for the concave shoulders.
    /// Single unified content width shared by both notch and menu bar cards.
    /// Keeps the visible body below the notch at a consistent golden-like ~1.61:1 ratio.
    var openWidth: CGFloat { max(Self.bodyWidth, closedWidth + 40) }
    var openHeight: CGFloat { height + Self.bodyRestHeight }
    var canvasSize: CGSize { CGSize(width: openWidth + 24, height: openHeight + 20) }
}

@MainActor enum NotchAnimationSpec {
    static let closedTopRadius: CGFloat = 6
    static let openTopRadius: CGFloat = 14
    static let closedBottomRadius: CGFloat = 12
    static let openBottomRadius: CGFloat = 22

    static let closeDuration: TimeInterval = 0.32
    static let fadeOutDuration: TimeInterval = 0.14

    static func animateClosure(reduced: Bool, changes: @escaping () -> Void) async {
        let duration = reduced ? 0.0 : closeDuration
        if #available(macOS 14, *) {
            await withCheckedContinuation { (continuation: CheckedContinuation<Void, Never>) in
                withAnimation(reduced ? nil : .timingCurve(0.4, 0, 0.2, 1, duration: duration), completionCriteria: .removed, changes) {
                    continuation.resume()
                }
            }
        } else {
            // macOS 13 has no animation completion callback. This non-spring curve
            // has a bounded duration; wait for it plus a small scheduling margin.
            withAnimation(reduced ? nil : .timingCurve(0.4, 0, 0.2, 1, duration: duration), changes)
            try? await Task.sleep(nanoseconds: UInt64((duration + 0.05) * 1_000_000_000))
        }
    }

    static func fadeOut(_ panel: NSPanel) async {
        await withCheckedContinuation { (continuation: CheckedContinuation<Void, Never>) in
            NSAnimationContext.runAnimationGroup { context in
                context.duration = fadeOutDuration
                context.timingFunction = CAMediaTimingFunction(name: .easeOut)
                panel.animator().alphaValue = 0
            } completionHandler: { continuation.resume() }
        }
    }
}

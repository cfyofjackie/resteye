import Foundation
import CoreGraphics

enum ReminderPlacement: String, CaseIterable {
    case notch
    case menuBar

    static func effective(
        preferred: ReminderPlacement,
        autoSwitchOnExternalDisplay: Bool,
        activeScreenHasNotch: Bool
    ) -> ReminderPlacement {
        if preferred == .menuBar { return .menuBar }
        if autoSwitchOnExternalDisplay && !activeScreenHasNotch { return .menuBar }
        return .notch
    }
}

enum MenuBarPlacement {
    static func isAnchorVisible(_ anchor: CGRect, on screenFrame: CGRect) -> Bool {
        guard anchor.width > 1, anchor.height > 1 else { return false }
        return screenFrame.insetBy(dx: -4, dy: -4).contains(CGPoint(x: anchor.midX, y: anchor.midY))
    }

    static func frame(anchor: CGRect, visible: CGRect, size: CGSize) -> CGRect {
        let x = min(max(anchor.midX - size.width / 2, visible.minX + 8), visible.maxX - size.width - 8)
        let top = min(anchor.minY - 6, visible.maxY - 4)
        return CGRect(x: x, y: max(visible.minY + 8, top - size.height), width: size.width, height: size.height)
    }

    static func topCenterFrame(visible: CGRect, size: CGSize) -> CGRect {
        let x = min(max(visible.midX - size.width / 2, visible.minX + 8), visible.maxX - size.width - 8)
        let top = visible.maxY - 4
        return CGRect(x: x, y: max(visible.minY + 8, top - size.height), width: size.width, height: size.height)
    }
}

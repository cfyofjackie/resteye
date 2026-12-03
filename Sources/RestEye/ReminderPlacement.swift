import Foundation
import CoreGraphics

enum ReminderPlacement: String, CaseIterable {
    case notch
    case menuBar
}

enum MenuBarPlacement {
    static func frame(anchor: CGRect, visible: CGRect, size: CGSize) -> CGRect {
        let x = min(max(anchor.midX - size.width / 2, visible.minX + 8), visible.maxX - size.width - 8)
        let top = min(anchor.minY - 6, visible.maxY - 4)
        return CGRect(x: x, y: max(visible.minY + 8, top - size.height), width: size.width, height: size.height)
    }
}

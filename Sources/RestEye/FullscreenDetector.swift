import AppKit
import CoreGraphics

// Uses public window geometry only: no screenshots, titles, or accessibility permission.
@MainActor enum FullscreenDetector {
    static func isFullscreen() -> Bool {
        fullscreenApplicationPID() != nil
    }

    static func fullscreenApplicationPID() -> pid_t? {
        guard let pid = NSWorkspace.shared.frontmostApplication?.processIdentifier else { return nil }
        if NSApp.currentSystemPresentationOptions.contains(.fullScreen) { return pid }
        guard let windows = CGWindowListCopyWindowInfo([.optionOnScreenOnly, .excludeDesktopElements], kCGNullWindowID) as? [[String: Any]] else { return nil }
        let screens = NSScreen.screens
        let primaryTop = screens.first?.frame.maxY ?? 0
        for window in windows {
            guard (window[kCGWindowOwnerPID as String] as? NSNumber)?.int32Value == pid,
                  (window[kCGWindowLayer as String] as? NSNumber)?.intValue == 0,
                  let dictionary = window[kCGWindowBounds as String] as? NSDictionary,
                  let cgFrame = CGRect(dictionaryRepresentation: dictionary) else { continue }
            let frame = CGRect(x: cgFrame.minX, y: primaryTop - cgFrame.maxY, width: cgFrame.width, height: cgFrame.height)
            if screens.contains(where: { screen in
                FullscreenWindowGeometry.matches(window: frame, screen: screen.frame, safeTop: screen.safeAreaInsets.top)
            }) { return pid }
        }
        return nil
    }
}

enum FullscreenWindowGeometry {
    static func matches(window: CGRect, screen: CGRect, safeTop: CGFloat) -> Bool {
        let tolerance: CGFloat = 3
        return abs(window.minX - screen.minX) <= tolerance
            && abs(window.maxX - screen.maxX) <= tolerance
            && abs(window.minY - screen.minY) <= tolerance
            && window.maxY >= screen.maxY - safeTop - tolerance
            && window.maxY <= screen.maxY + tolerance
    }
}

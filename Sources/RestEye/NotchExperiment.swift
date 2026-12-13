import AppKit
import SwiftUI

// Only the surface changes size. The hosting window and the content stay fixed.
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
    let width: CGFloat
    let height: CGFloat
    var closedWidth: CGFloat { width + 12 } // Room for the concave shoulders.
    var openWidth: CGFloat { max(300, closedWidth + 48) }
    var openHeight: CGFloat { height + 194 }
    var canvasSize: CGSize { CGSize(width: openWidth + 24, height: openHeight + 20) }
}

@MainActor final class NotchPlayback: ObservableObject {
    let motion = MascotMotion()
    @Published var expanded = false
    @Published var contentVisible = false
    @Published var sleeping = false
    @Published var restMode = false
    @Published var blinkPrompt = false
    @Published var session = EyeRestSession()
    @Published var configuredDuration = 20
    @Published var menuBar = false
    @Published var showNotchShortcuts = false
    @Published var idlePrompt = NotchCopyDeck.idlePrompts[0]
    @Published var finishedPrompt = NotchCopyDeck.finishedPrompts[0]
    @Published var blinkCopy = NotchCopyDeck.blinkPrompts[0]

    var showsShortcuts: Bool { menuBar || showNotchShortcuts }

    func expandedHeight(for metrics: NotchMetrics) -> CGFloat {
        if blinkPrompt { return metrics.height + 154 }
        if restMode { return metrics.openHeight }
        return metrics.height + 164
    }

    weak var gazeWindow: NSWindow?
    var pointerSample: ((CGFloat) -> NotchGazeMotion.PointerSample?)?
    var durationProvider: () -> Int = { 20 }
    var longBreakDurationProvider: () -> Int = { 300 }
    var activityProvider: () -> EyeRestActivity = { .lookingAway }
    var onStart: (() -> Void)?
    var onLater: (() -> Void)?
    var onFinishEarly: (() -> Void)?
    var onClose: (() -> Void)?
    func start(blinking: Bool = false) {
        session.start(blinking: blinking, duration: durationProvider())
        restMode = true
        onStart?()
    }
    func prepare(activity: EyeRestActivity? = nil) {
        guard session.phase == .invitation else { return }
        let selected = activity ?? activityProvider()
        session.prepare(activity: selected, duration: selected == .longBreak ? longBreakDurationProvider() : durationProvider())
    }
    func startActivity(_ activity: EyeRestActivity) {
        guard !session.running else { return }
        session.cancel()
        prepare(activity: activity)
        restMode = true
        onStart?()
    }
}

struct BlinkReminderView: View {
    let copy: NotchCopyPair
    var close: () -> Void
    var body: some View {
        VStack(spacing: 6) {
            Color.clear.frame(width: 60, height: 50)
            Text(copy.title).font(.system(size: 14, weight: .medium))
            Text(copy.subtitle)
                .font(.system(size: 11)).foregroundStyle(.white.opacity(0.65))
            Button(copy.action, action: close).buttonStyle(RestActionStyle())
        }.foregroundStyle(.white)
    }
}

struct EyeRestContent: View {
    @ObservedObject var playback: NotchPlayback
    let shaded: Bool
    @Environment(\.accessibilityReduceMotion) private var reduced
    private var preparationCaption: String {
        switch playback.session.activity {
        case .lookingAway: return ""
        case .closedEyes: return "准备闭眼小憩 · 10 秒"
        case .combined: return "望远 20 秒 → 闭眼 10 秒"
        case .longBreak: return "准备离屏休息 · \(playback.session.preparedDuration / 60) 分钟"
        }
    }
    var body: some View {
        VStack(spacing: 8) {
            if playback.session.phase == .preparing {
                VStack(spacing: 6) {
                    Text(preparationCaption.isEmpty ? " " : preparationCaption)
                        .font(.system(size: 12, weight: .medium)).foregroundStyle(.white.opacity(0.8))
                        .frame(height: 14).accessibilityHidden(preparationCaption.isEmpty)
                    Text("\(playback.session.remaining)")
                        .font(.system(size: 88, weight: .medium, design: .rounded))
                        .monospacedDigit().frame(width: 82, height: 106).offset(x: -30)
                        .accessibilityLabel("准备倒计时，\(playback.session.remaining)")
                    Button("稍后提醒") { playback.onLater?() }
                }
                .frame(height: 164)
                .transition(.opacity)
            } else {
            Color.clear.frame(height: 82)
            switch playback.session.phase {
            case .invitation:
                Text("一起看看窗外吧").font(.system(size: 14, weight: .medium))
                Text("找个约 6 米外的物体，看 \(playback.configuredDuration) 秒")
                    .font(.system(size: 11)).foregroundStyle(.white.opacity(0.65))
                HStack {
                    Button("稍后提醒") { playback.onLater?() }
                    Button("开始 \(playback.configuredDuration) 秒") { playback.start() }
                }
            case .lookingAway:
                Text(playback.session.activity == .combined ? "1/2 · 先看看真实的远处" : "看看真实的远处").font(.system(size: 14, weight: .medium))
                Text(playback.session.activity == .combined
                     ? "\(playback.session.remaining) 秒 · 接着闭眼 10 秒"
                     : "\(playback.session.remaining) 秒 · 不用盯着这里")
                    .font(.system(size: 11.5)).monospacedDigit().foregroundStyle(.white.opacity(0.62))
                Button("结束计时") { playback.onFinishEarly?() }
            case .closedEyes:
                Text(playback.session.activity == .combined ? "2/2 · 现在轻轻闭眼" : "轻轻闭眼，小憩一会儿").font(.system(size: 14, weight: .medium))
                Text("\(playback.session.remaining) 秒 · 不用用力，也不用看这里")
                    .font(.system(size: 11)).monospacedDigit().foregroundStyle(.white.opacity(0.65))
                Button("结束这次计时") { playback.onFinishEarly?() }
            case .awayFromScreen:
                Text("离开屏幕，走动一下").font(.system(size: 14, weight: .medium))
                Text(String(format: "%02d:%02d · 不用在这里等", playback.session.remaining / 60, playback.session.remaining % 60))
                    .font(.system(size: 12)).monospacedDigit().foregroundStyle(.white.opacity(0.65))
                Button("结束这次计时") { playback.onFinishEarly?() }
            case .preparing:
                EmptyView()
            case .blinking:
                Text("自然眨眨眼，放松一下").font(.system(size: 14, weight: .medium))
                Text("轻轻闭合、睁开，不用用力")
                    .font(.system(size: 11)).foregroundStyle(.white.opacity(0.65))
                Button("结束示范") { playback.onFinishEarly?() }
            case .finished:
                Text(playback.finishedPrompt.title).font(.system(size: 14, weight: .medium))
                Text(playback.finishedPrompt.subtitle)
                    .font(.system(size: 11)).foregroundStyle(.white.opacity(0.65))
                Button(playback.finishedPrompt.action) { playback.onClose?() }
            }
            }
        }
        .foregroundStyle(.white)
        .buttonStyle(RestActionStyle())
        .controlSize(.small)
        .preferredColorScheme(.dark)
        .animation(reduced ? nil : .easeInOut(duration: 0.18), value: playback.session.phase)
        .onAppear { playback.prepare() }
    }
}

struct RestActionStyle: ButtonStyle {
    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .font(.system(size: 11, weight: .medium))
            .foregroundStyle(.white.opacity(configuration.isPressed ? 0.7 : 0.9))
            .padding(.horizontal, 12).padding(.vertical, 6)
            .background(RoundedRectangle(cornerRadius: 7).fill(.white.opacity(configuration.isPressed ? 0.23 : 0.14)))
            .contentShape(RoundedRectangle(cornerRadius: 7))
    }
}

struct NotchExperimentView: View {
    @ObservedObject var playback: NotchPlayback
    let metrics: NotchMetrics
    let shaded: Bool
    var mascot: MascotKind = .cat
    var dogInk: DogInk = .monochrome

    var body: some View {
        let surface = NotchSurface(topRadius: playback.expanded ? 14 : 6,
                                   bottomRadius: playback.expanded ? 22 : 12, floating: playback.menuBar)
        VStack(spacing: 4) {
            if playback.blinkPrompt {
                BlinkReminderView(copy: playback.blinkCopy, close: { playback.onClose?() })
            } else if playback.restMode {
                EyeRestContent(playback: playback, shaded: shaded)
            } else {
                Color.clear.frame(width: 76, height: playback.showsShortcuts ? 52 : MascotStage.companionViewportHeight)
                Text(playback.idlePrompt)
                    .font(.system(size: 12, weight: .medium))
                    .foregroundStyle(.white.opacity(0.78))
                if playback.showsShortcuts {
                    HStack {
                        Button("看窗外") {
                            playback.session.cancel()
                            playback.prepare(activity: .lookingAway)
                            withAnimation(.easeInOut(duration: 0.25)) { playback.restMode = true }
                            playback.onStart?()
                        }
                        Button("闭眼小憩") { playback.startActivity(.closedEyes) }
                        Button("眨眨眼") { playback.start(blinking: true) }
                    }.buttonStyle(RestActionStyle()).controlSize(.small).preferredColorScheme(.dark)
                    HStack {
                        Button("组合休息") { playback.startActivity(.combined) }
                        Button("离屏 \(playback.longBreakDurationProvider() / 60) 分钟") { playback.startActivity(.longBreak) }
                    }.buttonStyle(RestActionStyle()).controlSize(.small).preferredColorScheme(.dark)
                }
            }
        }
        .overlay(alignment: .top) {
            MascotStage(playback: playback, motion: playback.motion, shaded: shaded, width: metrics.openWidth, mascot: mascot, dogInk: dogInk)
                .allowsHitTesting(false)
        }
        .padding(.top, metrics.height + (playback.menuBar ? 12 : 8))
        .frame(width: metrics.openWidth, height: metrics.openHeight, alignment: .top)
        .opacity(playback.contentVisible ? 1 : 0)
        // The content does not reflow, and it cannot escape the moving black surface.
        .frame(width: playback.expanded || playback.menuBar ? metrics.openWidth : metrics.closedWidth,
               height: playback.expanded || playback.menuBar ? playback.expandedHeight(for: metrics) : metrics.height,
               alignment: .top)
        .background(.black)
        .clipShape(surface)
        .opacity(playback.menuBar && !playback.expanded ? 0 : 1)
        .offset(y: playback.menuBar && !playback.expanded ? -8 : 0)
        .frame(width: metrics.canvasSize.width, height: metrics.canvasSize.height, alignment: .top)
        .ignoresSafeArea()
    }
}

@MainActor final class NotchExperiment {
    var isRestRunning: Bool { !requestedClose && !closing && playback?.session.running == true }
    private(set) var panel: NSPanel?
    private var task: Task<Void, Never>?
    private var hoverTimer: Timer?
    private var hoverGate = NotchHoverGate()
    private var closing = false
    private var playback: NotchPlayback?
    private var activeMetrics: NotchMetrics?
    private var requestedClose = false
    private var holdUntil = Date.distantPast
    private var copyDeck = NotchCopyDeck()
    var onLater: (() -> Void)?
    var onRestComplete: (() -> Void)?
    private var contextMenuOpen = false
    var contextMenuStateProvider: (() -> NotchContextMenuState)?
    var onTogglePause: (() -> Void)?
    var onToggleFullscreenPause: (() -> Void)?
    var onOpenSettings: (() -> Void)?
    var onQuit: (() -> Void)?
    var showNotchShortcuts = false {
        didSet { playback?.showNotchShortcuts = showNotchShortcuts }
    }
    var restDuration: () -> Int = { 20 }
    var restActivity: () -> EyeRestActivity = { .lookingAway }
    var longBreakDuration: () -> Int = { 300 }
    var canPresent: () -> Bool = { true }
    var placementProvider: () -> ReminderPlacement = { .notch }
    var mascotProvider: () -> (MascotKind, DogInk) = { (.cat, .monochrome) }
    var menuBarAnchor: () -> (CGRect, NSScreen?)? = { nil }
    private var outsideMonitor: Any?
    private var localMonitor: Any?
    private var hoverSuppressed = false
    private var afterClose: (() -> Void)?

    func startHovering(shaded: @escaping () -> Bool, enabled: @escaping () -> Bool) {
        hoverTimer?.invalidate()
        let timer = Timer(timeInterval: 0.10, repeats: true) { [weak self] _ in
            Task { @MainActor in self?.checkHover(shaded: shaded(), enabled: enabled()) }
        }
        // This checks pointer position only; it does not drive or limit animation frames.
        RunLoop.main.add(timer, forMode: .common)
        hoverTimer = timer
    }

    private func placement(preferredScreen: NSScreen?) -> (metrics: NotchMetrics, frame: CGRect)? {
        let floating = placementProvider() == .menuBar
        let anchor = menuBarAnchor()
        guard let screen = (floating ? anchor?.1 : NSScreen.screens.first(where: { $0.safeAreaInsets.top > 0 })) ?? preferredScreen ?? NSScreen.main else { return nil }
        let left = screen.auxiliaryTopLeftArea
        let right = screen.auxiliaryTopRightArea
        let width = left.flatMap { l in right.map { $0.minX - l.maxX } } ?? 160
        let center = left.flatMap { l in right.map { (l.maxX + $0.minX) / 2 } } ?? screen.frame.midX
        let metrics = NotchMetrics(width: floating ? 160 : max(1, width), height: floating ? 0 : max(1, screen.safeAreaInsets.top > 0 ? screen.safeAreaInsets.top : 26))
        let size = metrics.canvasSize
        if floating {
            let visible = screen.visibleFrame
            let button = anchor?.0 ?? CGRect(x: visible.maxX - 60, y: visible.maxY, width: 24, height: 24)
            return (metrics, MenuBarPlacement.frame(anchor: button, visible: visible, size: size))
        }
        return (metrics, CGRect(x: center - size.width / 2, y: screen.frame.maxY - size.height, width: size.width, height: size.height))
    }

    private func hostingView(playback: NotchPlayback, metrics: NotchMetrics, shaded: Bool) -> NSView {
        let (mascot, dogInk) = mascotProvider()
        let hosting = RestHostingView(rootView: NotchExperimentView(playback: playback, metrics: metrics, shaded: shaded, mascot: mascot, dogInk: dogInk))
        hosting.contextMenuStateProvider = { [weak self] in self?.contextMenuStateProvider?() }
        hosting.onTogglePause = { [weak self] in self?.onTogglePause?() }
        hosting.onToggleFullscreenPause = { [weak self] in self?.onToggleFullscreenPause?() }
        hosting.onOpenSettings = { [weak self] in
            self?.onOpenSettings?()
            if !playback.session.running { self?.requestedClose = true }
        }
        hosting.onQuit = { [weak self] in self?.onQuit?() }
        hosting.onMenuTracking = { [weak self] tracking in self?.contextMenuOpen = tracking }
        return hosting
    }

    func prepareForQuickMenu() {
        guard placementProvider() == .menuBar else { return }
        // Clicking the icon always opens its quick menu, even if hovering opened the cat first.
        // Keep a running session alive; only withdraw its window while the menu is used.
        hoverSuppressed = true
        hoverGate = NotchHoverGate()
        panel?.orderOut(nil)
    }

    func suspendPresentation() {
        playback?.session.cancel()
        afterClose = nil
        requestedClose = true
        holdUntil = .distantPast
        hoverGate = NotchHoverGate()
        panel?.orderOut(nil)
    }

    private func dismissMenuBar() {
        guard placementProvider() == .menuBar, let panel = panel, panel.isVisible else { return }
        hoverSuppressed = true
        if playback?.session.running == true { panel.orderOut(nil) }
        else { requestedClose = true }
    }

    private func configureOutsideClicks(menuBar: Bool) {
        if let monitor = outsideMonitor { NSEvent.removeMonitor(monitor) }
        if let monitor = localMonitor { NSEvent.removeMonitor(monitor) }
        outsideMonitor = nil; localMonitor = nil
        guard menuBar else { return }
        let events: NSEvent.EventTypeMask = [.leftMouseDown, .rightMouseDown, .otherMouseDown]
        outsideMonitor = NSEvent.addGlobalMonitorForEvents(matching: events) { [weak self] _ in
            MainActor.assumeIsolated { self?.dismissMenuBar() }
        }
        localMonitor = NSEvent.addLocalMonitorForEvents(matching: events.union(.keyDown)) { [weak self] event in
            let keep = MainActor.assumeIsolated {
                guard let self = self, let panel = self.panel, panel.isVisible else { return true }
                if event.window?.level == .popUpMenu { return true }
                if event.type == .keyDown {
                    if event.keyCode == 53 { self.dismissMenuBar(); return false }
                    return true
                }
                if event.window === panel { return true }
                if self.menuBarAnchor()?.0.contains(NSEvent.mouseLocation) == true { return true }
                self.dismissMenuBar()
                return true
            }
            return keep ? event : nil
        }
    }

    private func checkHover(shaded: Bool, enabled: Bool) {
        let menuBar = placementProvider() == .menuBar
        if let panel = panel, let playback = playback, !closing, playback.menuBar != menuBar,
           let layout = placement(preferredScreen: panel.screen) {
            hoverGate = NotchHoverGate()
            hoverSuppressed = false
            playback.menuBar = menuBar
            activeMetrics = layout.metrics
            panel.setFrame(layout.frame, display: false)
            panel.contentView = hostingView(playback: playback, metrics: layout.metrics, shaded: shaded)
            configureOutsideClicks(menuBar: menuBar)
        }
        guard let screen = (menuBar ? menuBarAnchor()?.1 : NSScreen.screens.first(where: { $0.safeAreaInsets.top > 0 })) ?? panel?.screen else {
            hoverGate.update(inside: false, now: Date.timeIntervalSinceReferenceDate)
            return
        }
        let hasNotch = screen.safeAreaInsets.top > 0
        let left = screen.auxiliaryTopLeftArea
        let right = screen.auxiliaryTopRightArea
        let notchTrigger = CGRect(x: (left?.maxX ?? screen.frame.midX - 80) - 4,
                             y: screen.frame.maxY - screen.safeAreaInsets.top - 6,
                             width: (right?.minX ?? screen.frame.midX + 80) - (left?.maxX ?? screen.frame.midX - 80) + 8,
                             height: screen.safeAreaInsets.top + 6)
        let trigger = menuBar ? (menuBarAnchor()?.0 ?? .zero) : notchTrigger
        let point = NSEvent.mouseLocation
        var region = trigger
        if let panel = panel, panel.isVisible, !closing, let metrics = activeMetrics, let playback = playback {
            region = expandedRegion(in: panel, metrics: metrics, playback: playback)
            panel.ignoresMouseEvents = !containsPointer(point, in: region, floating: menuBar)
        } else { panel?.ignoresMouseEvents = true }
        let inside = point.x >= region.minX - 4 && point.x <= region.maxX + 4 && point.y >= region.minY - 4 && point.y <= region.maxY
        let overTrigger = point.x >= trigger.minX && point.x <= trigger.maxX && point.y >= trigger.minY && point.y <= trigger.maxY
        if menuBar && hoverSuppressed {
            hoverGate = NotchHoverGate()
            if !overTrigger { hoverSuppressed = false }
            return
        }
        hoverGate.update(inside: enabled && (menuBar || hasNotch) && (inside || overTrigger), now: Date.timeIntervalSinceReferenceDate)
        if hoverGate.active && (panel == nil || panel?.isVisible == false) { show(shaded: shaded, preferredScreen: screen, fromHover: true) }
    }

    private func expandedRegion(in panel: NSPanel, metrics: NotchMetrics, playback: NotchPlayback) -> CGRect {
        let height = playback.expandedHeight(for: metrics)
        return CGRect(x: panel.frame.midX - metrics.openWidth / 2, y: panel.frame.maxY - height,
                      width: metrics.openWidth, height: height)
    }

    private func containsPointer(_ point: CGPoint, in region: CGRect, floating: Bool) -> Bool {
        let local = CGPoint(x: point.x - region.minX, y: region.maxY - point.y)
        let surface = NotchSurface(topRadius: 14, bottomRadius: 22, floating: floating)
        return surface.path(in: CGRect(origin: .zero, size: region.size)).contains(local)
    }

    private func pointerSample(eyeCenterY: CGFloat) -> NotchGazeMotion.PointerSample? {
        guard !closing, !contextMenuOpen, let panel, panel.isVisible, let playback,
              playback.expanded, playback.contentVisible, let metrics = activeMetrics else { return nil }
        let region = expandedRegion(in: panel, metrics: metrics, playback: playback)
        let point = NSEvent.mouseLocation
        let top = region.maxY - metrics.height
        guard point.y <= top, containsPointer(point, in: region, floating: false) else { return nil }
        let dx = point.x - region.midX
        // The drawing uses downward-positive coordinates and starts 8pt below the notch.
        let dy = top - 8 - eyeCenterY - point.y
        let travel = max(100, hypot(dx, dy))
        let ux = dx / travel
        let uy = dy / travel
        // Ease diagonal reach slightly so the pupil keeps an even white rim in an elliptical sclera.
        let diagonalRim = 1 - 0.12 * abs(ux * uy) * 2
        let offset = CGSize(width: ux * 0.036 * diagonalRim, height: uy * 0.042 * diagonalRim)
        return NotchGazeMotion.PointerSample(location: point, offset: offset)
    }

    func showBlinkReminder(shaded: Bool, preferredScreen: NSScreen?) -> Bool {
        guard panel == nil else { return false }
        show(shaded: shaded, preferredScreen: preferredScreen, blinkReminder: true)
        return panel != nil
    }

    func show(shaded: Bool, preferredScreen: NSScreen?, fromHover: Bool = false, invitation: Bool = false, blinkReminder: Bool = false, activity: EyeRestActivity? = nil) {
        guard canPresent() else { return }
        // Repeated preview clicks never replace a window halfway through its motion.
        if let panel = panel {
            if closing {
                if !fromHover {
                    afterClose = { [weak self] in self?.show(shaded: shaded, preferredScreen: preferredScreen, invitation: invitation, blinkReminder: blinkReminder, activity: activity) }
                }
                return
            }
            if placementProvider() == .menuBar, !closing { panel.orderFrontRegardless() }
            if invitation, !closing, let playback = playback, !playback.session.running {
                playback.session.cancel()
                playback.prepare(activity: activity)
                playback.blinkPrompt = false
                withAnimation(.easeInOut(duration: 0.25)) { playback.restMode = true }
                holdUntil = Date().addingTimeInterval(12)
            }
            return
        }
        guard let layout = placement(preferredScreen: preferredScreen) else { return }
        let metrics = layout.metrics
        activeMetrics = metrics
        let panel = RestPanel(contentRect: layout.frame, styleMask: [.borderless, .nonactivatingPanel], backing: .buffered, defer: false)
        panel.isOpaque = false
        panel.backgroundColor = .clear
        panel.hasShadow = false
        panel.ignoresMouseEvents = true
        panel.level = NSWindow.Level(rawValue: NSWindow.Level.statusBar.rawValue + 1)
        panel.collectionBehavior = [.canJoinAllSpaces, .fullScreenAuxiliary, .stationary, .ignoresCycle]
        panel.isReleasedWhenClosed = false
        let playback = NotchPlayback()
        playback.menuBar = placementProvider() == .menuBar
        playback.showNotchShortcuts = showNotchShortcuts
        playback.idlePrompt = copyDeck.nextIdle()
        playback.blinkCopy = copyDeck.nextBlink()
        playback.finishedPrompt = copyDeck.nextFinished()
        playback.gazeWindow = panel
        playback.pointerSample = { [weak self] eyeCenterY in self?.pointerSample(eyeCenterY: eyeCenterY) }
        playback.durationProvider = restDuration
        playback.longBreakDurationProvider = longBreakDuration
        playback.activityProvider = restActivity
        playback.configuredDuration = restDuration()
        playback.restMode = invitation
        if invitation { playback.prepare(activity: activity) }
        playback.blinkPrompt = blinkReminder
        playback.onStart = { [weak self] in self?.holdUntil = Date().addingTimeInterval(12) }
        playback.onLater = { [weak self] in self?.onLater?(); self?.requestedClose = true }
        playback.onFinishEarly = { [weak self] in
            guard let self, let playback = self.playback else { return }
            playback.finishedPrompt = self.copyDeck.nextFinished()
            playback.session.finishEarly()
            self.holdUntil = Date().addingTimeInterval(3)
        }
        playback.onClose = { [weak self] in self?.requestedClose = true }
        self.playback = playback
        requestedClose = false
        holdUntil = Date().addingTimeInterval(blinkReminder ? 6 : (invitation ? 12 : (fromHover ? 0 : 4.5)))
        panel.contentView = hostingView(playback: playback, metrics: metrics, shaded: shaded)
        panel.contentView?.layoutSubtreeIfNeeded()
        self.panel = panel
        configureOutsideClicks(menuBar: playback.menuBar)
        closing = false
        panel.orderFrontRegardless()

        task = Task { @MainActor [weak self] in
            guard let self = self else { return }
            let reduced = NSWorkspace.shared.accessibilityDisplayShouldReduceMotion
            // Give the hosting view its first collapsed frame before changing state.
            do { try await Task.sleep(nanoseconds: 40_000_000) } catch { return }
            withAnimation(reduced ? nil : .spring(response: 0.42, dampingFraction: 0.9)) {
                playback.expanded = true
            }
            do { try await Task.sleep(nanoseconds: 100_000_000) } catch { return }
            withAnimation(.easeOut(duration: reduced ? 0.12 : 0.20)) { playback.contentVisible = true }
            while !self.requestedClose && (Date() < self.holdUntil || (self.hoverGate.active && !playback.blinkPrompt) || playback.session.running || self.contextMenuOpen) {
                guard self.canPresent() else { break }
                if !playback.session.running, playback.configuredDuration != self.restDuration() {
                    playback.configuredDuration = self.restDuration()
                }
                var next = playback.session
                let oldPhase = next.phase
                let oldRemaining = next.remaining
                let completedRest = next.tick()
                guard !self.requestedClose else { break }
                if next.phase != oldPhase || next.remaining != oldRemaining { playback.session = next }
                if oldPhase != next.phase, next.phase == .finished {
                    playback.finishedPrompt = self.copyDeck.nextFinished()
                    self.holdUntil = Date().addingTimeInterval(3)
                    if completedRest { self.onRestComplete?() }
                }
                do { try await Task.sleep(nanoseconds: 100_000_000) } catch { return }
            }
            self.closing = true
            playback.sleeping = true
            if !reduced {
                do { try await Task.sleep(nanoseconds: 220_000_000) } catch { return }
            }
            // Content fades while the same surface closes; no empty-frame pause.
            withAnimation(.easeOut(duration: 0.12)) { playback.contentVisible = false }
            await self.animateClosure(reduced: reduced) { playback.expanded = false }
            guard !Task.isCancelled else { return }
            // The measured cutout is a rectangle, not the hardware's exact curved path.
            // Fade the final software edge away before removing the hosting window.
            await self.fadeOut(panel)
            guard self.panel === panel else { return }
            panel.orderOut(nil)
            self.configureOutsideClicks(menuBar: false)
            self.panel = nil
            self.playback = nil
            self.contextMenuOpen = false
            self.activeMetrics = nil
            self.closing = false
            self.task = nil
            let next = self.afterClose
            self.afterClose = nil
            next?()
        }
    }

    private func animateClosure(reduced: Bool, changes: @escaping () -> Void) async {
        let duration = reduced ? 0.0 : 0.32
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

    private func fadeOut(_ panel: NSPanel) async {
        await withCheckedContinuation { (continuation: CheckedContinuation<Void, Never>) in
            NSAnimationContext.runAnimationGroup { context in
                context.duration = 0.14
                context.timingFunction = CAMediaTimingFunction(name: .easeOut)
                panel.animator().alphaValue = 0
            } completionHandler: { continuation.resume() }
        }
    }
}

private final class RestPanel: NSPanel {
    override var canBecomeKey: Bool { false }
    override var canBecomeMain: Bool { false }
}

struct NotchContextMenuState {
    let statusText: String
    let isPaused: Bool
    let isStatusWarning: Bool
    let showsFullscreenPause: Bool
    let isFullscreenTemporarilyPaused: Bool
}

private final class RestHostingView<Content: View>: NSHostingView<Content>, NSMenuDelegate {
    var contextMenuStateProvider: (() -> NotchContextMenuState?)?
    var onTogglePause: (() -> Void)?
    var onToggleFullscreenPause: (() -> Void)?
    var onOpenSettings: (() -> Void)?
    var onQuit: (() -> Void)?
    var onMenuTracking: ((Bool) -> Void)?
    override func acceptsFirstMouse(for event: NSEvent?) -> Bool { true }
    override func menu(for event: NSEvent) -> NSMenu? {
        let menu = NSMenu()
        menu.autoenablesItems = false
        let state = contextMenuStateProvider?()

        if let state {
            let status = NSMenuItem(title: state.statusText, action: nil, keyEquivalent: "")
            status.isEnabled = false
            let dotColor: NSColor = state.isStatusWarning ? .systemOrange : .systemGreen
            let dotConfig = NSImage.SymbolConfiguration(pointSize: 9, weight: .regular)
                .applying(.init(paletteColors: [dotColor]))
            status.image = NSImage(systemSymbolName: "circle.fill", accessibilityDescription: nil)?
                .withSymbolConfiguration(dotConfig)
            menu.addItem(status)
            menu.addItem(.separator())
        }

        let pauseTitle = (state?.isPaused == true) ? "继续提醒" : "暂停提醒"
        let pauseIcon = (state?.isPaused == true) ? "play.circle" : "pause.circle"
        menu.addItem(makeActionItem(title: pauseTitle, symbol: pauseIcon, action: #selector(togglePauseFromMenu)))

        if let state, state.showsFullscreenPause {
            let fsTitle = state.isFullscreenTemporarilyPaused ? "恢复本次全屏提醒" : "本次全屏暂停提醒"
            let fsIcon = state.isFullscreenTemporarilyPaused ? "arrow.counterclockwise" : "rectangle.inset.filled"
            menu.addItem(makeActionItem(title: fsTitle, symbol: fsIcon, action: #selector(toggleFullscreenPauseFromMenu)))
        }

        menu.addItem(makeActionItem(title: "打开设置…", symbol: "gearshape", action: #selector(openSettingsFromMenu)))
        menu.addItem(.separator())
        menu.addItem(makeActionItem(title: "退出休息一下", symbol: "power", action: #selector(quitFromMenu)))

        menu.delegate = self
        return menu
    }
    private func makeActionItem(title: String, symbol: String, action: Selector) -> NSMenuItem {
        let item = NSMenuItem(title: title, action: action, keyEquivalent: "")
        item.target = self
        item.isEnabled = true
        item.image = NSImage(systemSymbolName: symbol, accessibilityDescription: nil)
        return item
    }
    override func rightMouseDown(with event: NSEvent) {
        if let menu = menu(for: event) { NSMenu.popUpContextMenu(menu, with: event, for: self) }
    }
    @objc private func togglePauseFromMenu() { onTogglePause?() }
    @objc private func toggleFullscreenPauseFromMenu() { onToggleFullscreenPause?() }
    @objc private func openSettingsFromMenu() { onOpenSettings?() }
    @objc private func quitFromMenu() { onQuit?() }
    func menuWillOpen(_ menu: NSMenu) { onMenuTracking?(true) }
    func menuDidClose(_ menu: NSMenu) { onMenuTracking?(false) }
}

// Hysteresis prevents accidental passes and brief departures from toggling the surface.
struct NotchHoverGate {
    private(set) var active = false
    private var enteredAt: TimeInterval?
    private var exitedAt: TimeInterval?

    mutating func update(inside: Bool, now: TimeInterval) {
        if inside {
            exitedAt = nil
            if enteredAt == nil { enteredAt = now }
            if now - (enteredAt ?? now) >= 0.20 { active = true }
        } else {
            enteredAt = nil
            if exitedAt == nil { exitedAt = now }
            if now - (exitedAt ?? now) >= 0.35 { active = false }
        }
    }
}

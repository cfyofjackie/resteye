import AppKit
import SwiftUI

// Surface geometry and close motion helpers live in NotchGeometry.swift.
@MainActor final class NotchPlayback: ObservableObject {
    let motion = MascotMotion()
    @Published var expanded = false
    @Published var contentVisible = false
    @Published var sleeping = false
    @Published var restMode = false
    @Published var blinkPrompt = false
    @Published var updatePrompt = false
    @Published var session = EyeRestSession()
    @Published var configuredDuration = 20
    @Published var menuBar = false
    @Published var showNotchShortcuts = false
    @Published var idlePrompt = NotchCopyDeck.idlePrompts[0]
    @Published var finishedPrompt = NotchCopyDeck.finishedPrompts[0]
    @Published var blinkCopy = NotchCopyDeck.blinkPrompts[0]
    var updater: AppUpdater?

    var showsShortcuts: Bool { showNotchShortcuts }

    func expandedHeight(for metrics: NotchMetrics) -> CGFloat {
        if updatePrompt { return metrics.height + NotchMetrics.bodyUpdateHeight }
        if blinkPrompt { return metrics.height + NotchMetrics.bodyBlinkHeight }
        if restMode { return metrics.openHeight }
        return metrics.height + NotchMetrics.bodyIdleHeight
    }

    weak var gazeWindow: NSWindow?
    var pointerSample: ((CGFloat) -> NotchGazeMotion.PointerSample?)?
    var durationProvider: () -> Int = { 20 }
    var closedEyesDurationProvider: () -> Int = { 10 }
    var longBreakDurationProvider: () -> Int = { 300 }
    var hapticEnabledProvider: () -> Bool = { true }
    var activityProvider: () -> EyeRestActivity = { .lookingAway }
    var onStart: (() -> Void)?
    var onLater: (() -> Void)?
    var onFinishEarly: (() -> Void)?
    var onClose: (() -> Void)?
    private(set) var source: RestTriggerSource

    init(source: RestTriggerSource = .automatic) { self.source = source }

    func start(blinking: Bool = false) {
        guard !session.running || session.phase == .preparing else { return }
        source = .manual
        session.start(blinking: blinking, duration: durationProvider())
        restMode = true
        onStart?()
    }
    func prepare(activity: EyeRestActivity? = nil) {
        guard session.phase == .invitation else { return }
        let selected = activity ?? activityProvider()
        let duration: Int
        switch selected {
        case .longBreak: duration = source == .automatic ? 60 : longBreakDurationProvider()
        case .closedEyes: duration = closedEyesDurationProvider()
        default: duration = durationProvider()
        }
        session.prepare(activity: selected, duration: duration)
    }
    func startActivity(_ activity: EyeRestActivity) {
        beginActivity(activity, source: .manual)
    }

    @discardableResult
    func beginActivity(_ activity: EyeRestActivity?, source: RestTriggerSource) -> Bool {
        guard !session.running else { return false }
        self.source = source
        session.cancel()
        prepare(activity: activity)
        blinkPrompt = false
        updatePrompt = false
        restMode = true
        onStart?()
        return true
    }
}

struct NotchUpdatePromptView: View {
    @ObservedObject var updater: AppUpdater
    var dismiss: () -> Void
    var keepInBackground: () -> Void

    var body: some View {
        VStack(spacing: 6) {
            Color.clear.frame(width: 60, height: 50)
            switch updater.state {
            case .available(let release):
                Text("有新版本 \(release.tagName) 啦")
                    .font(.system(size: 14, weight: .medium))
                Text(updater.canInstallInPlace ? "点一下后台下载，准备好再重启更新" : "点击前往 GitHub 下载最新版")
                    .font(.system(size: 11))
                    .foregroundStyle(.white.opacity(0.65))
                HStack(spacing: 8) {
                    Button("稍后再说") {
                        updater.dismissNotchPromptForCurrentRelease()
                        dismiss()
                    }
                    .buttonStyle(RestActionStyle())
                    Button(updater.canInstallInPlace ? "下载更新" : "前往下载") {
                        updater.downloadUpdate()
                    }
                    .buttonStyle(RestPrimaryActionStyle())
                }
            case .downloading(let release, let progress):
                Text("正在下载 \(release.tagName)…")
                    .font(.system(size: 14, weight: .medium))
                HStack(spacing: 8) {
                    ProgressView(value: progress)
                        .progressViewStyle(.linear)
                        .tint(.white)
                        .frame(width: 132)
                    Text("\(Int(progress * 100))%")
                        .font(.system(size: 11))
                        .monospacedDigit()
                        .foregroundStyle(.white.opacity(0.72))
                }
                Button("后台下载", action: keepInBackground)
                    .buttonStyle(RestActionStyle())
            case .readyToRestart(let release, _):
                Text("\(release.tagName) 已准备好啦")
                    .font(.system(size: 14, weight: .medium))
                Text("点击重启即可完成更新")
                    .font(.system(size: 11))
                    .foregroundStyle(.white.opacity(0.65))
                HStack(spacing: 8) {
                    Button("稍后", action: dismiss)
                        .buttonStyle(RestActionStyle())
                    Button("重启以更新") {
                        updater.restartToUpdate()
                    }
                    .buttonStyle(RestPrimaryActionStyle())
                }
            case .failed(let message):
                Text("更新暂时没成功")
                    .font(.system(size: 14, weight: .medium))
                Text(message)
                    .font(.system(size: 11))
                    .foregroundStyle(.white.opacity(0.65))
                    .lineLimit(1)
                HStack(spacing: 8) {
                    Button("关闭", action: dismiss)
                        .buttonStyle(RestActionStyle())
                    Button("前往下载页") {
                        updater.openReleasePage()
                        dismiss()
                    }
                    .buttonStyle(RestPrimaryActionStyle())
                }
            default:
                Text("当前已是最新版本")
                    .font(.system(size: 14, weight: .medium))
                Button("好的", action: dismiss)
                    .buttonStyle(RestActionStyle())
            }
        }
        .foregroundStyle(.white)
        .controlSize(.small)
        .preferredColorScheme(.dark)
    }
}

struct RestPrimaryActionStyle: ButtonStyle {
    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .font(.system(size: 11, weight: .semibold))
            .foregroundStyle(.black.opacity(configuration.isPressed ? 0.75 : 0.92))
            .padding(.horizontal, 12).padding(.vertical, 6)
            .background(RoundedRectangle(cornerRadius: 7).fill(.white.opacity(configuration.isPressed ? 0.82 : 0.96)))
            .contentShape(RoundedRectangle(cornerRadius: 7))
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
    @Environment(\.accessibilityReduceMotion) private var reduced
    private var preparationCaption: String {
        switch playback.session.activity {
        case .lookingAway: return ""
        case .closedEyes: return "准备闭眼小憩 · \(playback.session.preparedDuration) 秒"
        case .combined: return "望远 20 秒 → 闭眼 10 秒"
        case .longBreak:
            return playback.session.preparedDuration < 180
                ? "准备站起来转转 · \(playback.session.preparedDuration) 秒"
                : "准备离屏休息 · \(playback.session.preparedDuration / 60) 分钟"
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
                     : (playback.hapticEnabledProvider()
                        ? "\(playback.session.remaining) 秒 · 手放触控板，结束后轻震"
                        : "\(playback.session.remaining) 秒 · 不用盯着这里"))
                    .font(.system(size: 11.5)).monospacedDigit().foregroundStyle(.white.opacity(0.62))
                Button("结束计时") { playback.onFinishEarly?() }
            case .closedEyes:
                Text(playback.session.activity == .combined ? "2/2 · 现在轻轻闭眼" : "轻轻闭眼，小憩一会儿").font(.system(size: 14, weight: .medium))
                Text(playback.hapticEnabledProvider()
                     ? "\(playback.session.remaining) 秒 · 手放触控板，结束后轻震"
                     : "\(playback.session.remaining) 秒 · 不用用力，也不用看这里")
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
        let surface = NotchSurface(topRadius: playback.expanded ? NotchAnimationSpec.openTopRadius : NotchAnimationSpec.closedTopRadius,
                                   bottomRadius: playback.expanded ? NotchAnimationSpec.openBottomRadius : NotchAnimationSpec.closedBottomRadius,
                                   floating: playback.menuBar)
        VStack(spacing: 4) {
            if playback.updatePrompt, let updater = playback.updater {
                NotchUpdatePromptView(
                    updater: updater,
                    dismiss: { playback.onClose?() },
                    keepInBackground: { playback.onClose?() }
                )
            } else if playback.blinkPrompt {
                BlinkReminderView(copy: playback.blinkCopy, close: { playback.onClose?() })
            } else if playback.restMode {
                EyeRestContent(playback: playback)
            } else {
                Color.clear.frame(width: 76, height: playback.showsShortcuts ? 52 : MascotStage.companionViewportHeight)
                Text(playback.idlePrompt)
                    .font(.system(size: 12, weight: .medium))
                    .foregroundStyle(.white.opacity(0.78))
                if playback.showsShortcuts {
                    HStack {
                        Button("看窗外") {
                            withAnimation(.easeInOut(duration: 0.25)) { playback.startActivity(.lookingAway) }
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
        .padding(.top, metrics.height + 8)
        .frame(width: metrics.openWidth, height: metrics.openHeight, alignment: .top)
        .opacity(playback.contentVisible ? 1 : 0)
        // The content does not reflow, and it cannot escape the moving black surface.
        .frame(width: playback.expanded || playback.menuBar ? metrics.openWidth : metrics.closedWidth,
               height: playback.expanded ? playback.expandedHeight(for: metrics) : (playback.menuBar ? 28 : metrics.height),
               alignment: .top)
        .background(.black)
        .clipShape(surface)
        .opacity(playback.menuBar && !playback.expanded ? 0 : 1)
        .offset(y: playback.menuBar && !playback.expanded ? -4 : 0)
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
    private var holdUntil: TimeInterval = 0
    private var copyDeck = NotchCopyDeck()
    var onLater: (() -> Void)?
    var onRestComplete: ((EyeRestActivity, RestTriggerSource) -> Void)?
    private var contextMenuOpen = false
    private var quickMenuOpen = false
    var contextMenuStateProvider: (() -> NotchContextMenuState)?
    var onPause: ((PauseDuration) -> Void)?
    var onResume: (() -> Void)?
    var onToggleFullscreenPause: (() -> Void)?
    var onOpenSettings: (() -> Void)?
    var onQuit: (() -> Void)?
    var updater: AppUpdater?
    var showNotchShortcuts = false {
        didSet { playback?.showNotchShortcuts = showNotchShortcuts }
    }
    var restDuration: () -> Int = { 20 }
    var closedEyesDuration: () -> Int = { 10 }
    var hapticEnabled: () -> Bool = { true }
    var restActivity: () -> EyeRestActivity = { .lookingAway }
    var longBreakDuration: () -> Int = { 300 }
    var canPresent: () -> Bool = { true }
    var canPresentAutomatically: () -> Bool = { true }
    var placementProvider: () -> ReminderPlacement = { .notch }
    var mascotProvider: () -> (MascotKind, DogInk) = { (.cat, .monochrome) }
    var menuBarAnchor: () -> (CGRect, NSScreen?)? = { nil }
    private let outsideClicks = OutsideClickMonitors()
    private var hoverSuppressed = false
    private var pendingManualPresentation: (() -> Void)?

    deinit {
        hoverTimer?.invalidate()
        task?.cancel()
        if let panel {
            Task { @MainActor in Self.withdraw(panel) }
        }
    }

    func stop() {
        hoverTimer?.invalidate()
        hoverTimer = nil
        quickMenuOpen = false
        hoverSuppressed = false
        suspendPresentation()
    }

    func startHovering(shaded: @escaping () -> Bool, enabled: @escaping () -> Bool) {
        hoverTimer?.invalidate()
        let timer = Timer(timeInterval: 0.10, repeats: true) { [weak self] _ in
            MainActor.assumeIsolated { self?.checkHover(shaded: shaded(), enabled: enabled()) }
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
            let activeScreen = NSScreen.screens.first(where: { $0.frame.contains(NSEvent.mouseLocation) }) ?? screen
            if let anchor,
               let anchorScreen = anchor.1,
               anchorScreen === activeScreen,
               MenuBarPlacement.isAnchorVisible(anchor.0, on: anchorScreen.frame) {
                return (metrics, MenuBarPlacement.frame(anchor: anchor.0, visible: anchorScreen.visibleFrame, size: size))
            }
            return (metrics, MenuBarPlacement.topCenterFrame(visible: activeScreen.visibleFrame, size: size))
        }
        return (metrics, CGRect(x: center - size.width / 2, y: screen.frame.maxY - size.height, width: size.width, height: size.height))
    }

    private func hostingView(playback: NotchPlayback, metrics: NotchMetrics, shaded: Bool) -> NSView {
        let (mascot, dogInk) = mascotProvider()
        let hosting = RestHostingView(rootView: NotchExperimentView(playback: playback, metrics: metrics, shaded: shaded, mascot: mascot, dogInk: dogInk))
        hosting.contextMenuStateProvider = { [weak self] in self?.contextMenuStateProvider?() }
        hosting.onPause = { [weak self] duration in self?.onPause?(duration) }
        hosting.onResume = { [weak self] in self?.onResume?() }
        hosting.onToggleFullscreenPause = { [weak self] in self?.onToggleFullscreenPause?() }
        hosting.onOpenSettings = { [weak self] in
            if !playback.session.running { self?.requestedClose = true }
            self?.onOpenSettings?()
        }
        hosting.onQuit = { [weak self] in self?.onQuit?() }
        hosting.onMenuTracking = { [weak self] tracking in self?.contextMenuOpen = tracking }
        return hosting
    }

    func prepareForQuickMenu() {
        quickMenuOpen = true
        guard playback?.menuBar == true else { return }
        // Clicking the icon always opens its quick menu, even if hovering opened the cat first.
        // Keep a running session alive; only withdraw its window while the menu is used.
        hoverSuppressed = true
        hoverGate = NotchHoverGate()
        panel?.orderOut(nil)
    }

    func quickMenuDidClose() {
        quickMenuOpen = false
        restoreHiddenRest()
    }

    @discardableResult
    func restoreHiddenRest() -> Bool {
        guard !quickMenuOpen, canPresent(), isRestRunning,
              let panel, !panel.isVisible else { return false }
        panel.orderFrontRegardless()
        return true
    }

    func suspendAutomaticPresentation() {
        guard playback?.source != .manual else { return }
        HapticFeedback.cancel()
        closePresentation()
    }

    func suspendPresentation() {
        HapticFeedback.cancel()
        pendingManualPresentation = nil
        closePresentation()
    }

    private func closePresentation() {
        task?.cancel()
        task = nil
        outsideClicks.stop()
        if let panel { Self.withdraw(panel) }
        panel = nil
        playback = nil
        activeMetrics = nil
        contextMenuOpen = false
        requestedClose = false
        closing = false
        holdUntil = 0
        hoverGate = NotchHoverGate()
        let next = pendingManualPresentation
        pendingManualPresentation = nil
        next?()
    }

    private static func withdraw(_ panel: NSPanel) {
        panel.orderOut(nil)
        panel.contentView = nil
    }

    private func dismissMenuBar() {
        guard playback?.menuBar == true, let panel, panel.isVisible else { return }
        hoverSuppressed = true
        if isRestRunning { panel.orderOut(nil) }
        else { requestedClose = true }
    }

    private func configureOutsideClicks(menuBar: Bool) {
        guard menuBar else {
            outsideClicks.stop()
            return
        }
        outsideClicks.start(
            onOutside: { [weak self] in
                guard let self, !self.isRestRunning else { return }
                self.dismissMenuBar()
            },
            keepLocalEvent: { [weak self] event in
                guard let self, let panel = self.panel, panel.isVisible else { return true }
                if event.window?.level == .popUpMenu { return true }
                if event.type == .keyDown {
                    if event.keyCode == 53 { self.dismissMenuBar(); return false }
                    return true
                }
                if self.isRestRunning { return true }
                if event.window === panel { return true }
                if self.menuBarAnchor()?.0.contains(NSEvent.mouseLocation) == true { return true }
                self.dismissMenuBar()
                return true
            }
        )
    }

    private func checkHover(shaded: Bool, enabled: Bool) {
        let menuBar = placementProvider() == .menuBar
        if let panel, let playback, !closing, !requestedClose, playback.menuBar != menuBar,
           let layout = placement(preferredScreen: panel.screen) {
            hoverGate = NotchHoverGate()
            hoverSuppressed = false
            playback.menuBar = menuBar
            activeMetrics = layout.metrics
            panel.setFrame(layout.frame, display: false)
            panel.contentView = hostingView(playback: playback, metrics: layout.metrics, shaded: shaded)
            configureOutsideClicks(menuBar: menuBar)
            if menuBar && quickMenuOpen { panel.orderOut(nil) }
            else if !menuBar { restoreHiddenRest() }
        } else if let panel, let playback, !closing, !requestedClose, playback.menuBar, menuBar,
                  let pointerScreen = NSScreen.screens.first(where: { $0.frame.contains(NSEvent.mouseLocation) }),
                  panel.screen !== pointerScreen,
                  let layout = placement(preferredScreen: pointerScreen) {
            activeMetrics = layout.metrics
            panel.setFrame(layout.frame, display: true)
        }
        let now = ProcessInfo.processInfo.systemUptime
        guard let screen = (menuBar ? menuBarAnchor()?.1 : NSScreen.screens.first(where: { $0.safeAreaInsets.top > 0 })) ?? panel?.screen else {
            hoverGate.update(inside: false, now: now)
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
        hoverGate.update(inside: enabled && (menuBar || hasNotch) && (inside || overTrigger), now: now)
        if enabled && hoverGate.active && panel?.isVisible != true {
            show(shaded: shaded, preferredScreen: screen, fromHover: true)
        }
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
        guard !closing, !requestedClose, !contextMenuOpen, let panel, panel.isVisible, let playback,
              playback.expanded, playback.contentVisible, let metrics = activeMetrics else { return nil }
        let region = expandedRegion(in: panel, metrics: metrics, playback: playback)
        let point = NSEvent.mouseLocation
        let top = region.maxY - metrics.height
        guard point.y <= top, containsPointer(point, in: region, floating: playback.menuBar) else { return nil }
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

    func showUpdatePrompt(shaded: Bool, preferredScreen: NSScreen?) {
        guard canPresent(), !isRestRunning else { return }
        if let playback, !requestedClose, !closing {
            playback.updater = updater
            playback.blinkPrompt = false
            playback.restMode = false
            playback.updatePrompt = true
            hold(for: 10)
            if playback.menuBar, !quickMenuOpen { panel?.orderFrontRegardless() }
            return
        }
        showPresentation(shaded: shaded, preferredScreen: preferredScreen, fromHover: false,
                         invitation: false, prompt: nil, updatePrompt: true, activity: nil, source: .manual)
    }

    private enum LightPrompt { case blink, water }

    func showBlinkReminder(shaded: Bool, preferredScreen: NSScreen?) -> Bool {
        guard panel == nil else { return false }
        return showPresentation(shaded: shaded, preferredScreen: preferredScreen, fromHover: false,
                                invitation: false, prompt: .blink, updatePrompt: false, activity: nil, source: .automatic)
    }

    func showWaterReminder(shaded: Bool, preferredScreen: NSScreen?) -> Bool {
        guard panel == nil else { return false }
        return showPresentation(shaded: shaded, preferredScreen: preferredScreen, fromHover: false,
                                invitation: false, prompt: .water, updatePrompt: false, activity: nil, source: .automatic)
    }

    func previewBlinkReminder(shaded: Bool, preferredScreen: NSScreen?) {
        guard panel == nil || requestedClose || closing else { return }
        showPresentation(shaded: shaded, preferredScreen: preferredScreen, fromHover: false,
                         invitation: false, prompt: .blink, updatePrompt: false, activity: nil, source: .manual)
    }

    @discardableResult
    func show(shaded: Bool, preferredScreen: NSScreen?, fromHover: Bool = false, invitation: Bool = false,
              activity: EyeRestActivity? = nil, source: RestTriggerSource = .automatic) -> Bool {
        showPresentation(shaded: shaded, preferredScreen: preferredScreen, fromHover: fromHover,
                         invitation: invitation, prompt: nil, updatePrompt: false, activity: activity, source: source)
    }

    @discardableResult
    private func showPresentation(shaded: Bool, preferredScreen: NSScreen?, fromHover: Bool, invitation: Bool,
                                  prompt: LightPrompt?, updatePrompt: Bool, activity: EyeRestActivity?, source: RestTriggerSource) -> Bool {
        guard canPresent(), source == .manual || (canPresentAutomatically() && !quickMenuOpen) else { return false }
        if fromHover, restoreHiddenRest() { return true }
        if let panel, let playback {
            if requestedClose || closing {
                if source == .manual {
                    pendingManualPresentation = { [weak self] in
                        self?.showPresentation(shaded: shaded, preferredScreen: preferredScreen, fromHover: false,
                                               invitation: invitation, prompt: prompt, updatePrompt: updatePrompt, activity: activity, source: .manual)
                    }
                }
                return false
            }
            if source == .automatic, invitation,
               playback.restMode || playback.blinkPrompt || playback.updatePrompt || contextMenuOpen { return false }
            if playback.menuBar, !quickMenuOpen { panel.orderFrontRegardless() }
            guard invitation, source == .manual || panel.isVisible else { return false }
            if source == .manual && playback.source == .automatic { playback.session.cancel() }
            let started = withAnimation(.easeInOut(duration: 0.25)) {
                playback.beginActivity(activity, source: source)
            }
            return started && panel.isVisible
        }
        guard let layout = placement(preferredScreen: preferredScreen) else { return false }
        let blinkReminder = prompt != nil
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
        let playback = NotchPlayback(source: source)
        playback.menuBar = placementProvider() == .menuBar
        playback.showNotchShortcuts = showNotchShortcuts
        playback.idlePrompt = copyDeck.nextIdle()
        switch prompt {
        case .blink: playback.blinkCopy = copyDeck.nextBlink()
        case .water: playback.blinkCopy = copyDeck.nextWater()
        case nil: break
        }
        playback.finishedPrompt = copyDeck.nextFinished()
        playback.gazeWindow = panel
        playback.pointerSample = { [weak self] eyeCenterY in self?.pointerSample(eyeCenterY: eyeCenterY) }
        playback.durationProvider = restDuration
        playback.closedEyesDurationProvider = closedEyesDuration
        playback.longBreakDurationProvider = longBreakDuration
        playback.hapticEnabledProvider = hapticEnabled
        playback.activityProvider = restActivity
        playback.configuredDuration = restDuration()
        playback.blinkPrompt = blinkReminder
        playback.updatePrompt = updatePrompt
        playback.updater = updater
        playback.onStart = { [weak self] in self?.hold(for: 12) }
        playback.onLater = { [weak self] in
            self?.requestedClose = true
            self?.onLater?()
        }
        playback.onFinishEarly = { [weak self] in
            guard let self, let playback = self.playback else { return }
            playback.finishedPrompt = self.copyDeck.nextFinished()
            playback.session.finishEarly()
            self.hold(for: 3)
        }
        playback.onClose = { [weak self] in self?.requestedClose = true }
        self.playback = playback
        requestedClose = false
        hold(for: updatePrompt ? 10 : (blinkReminder ? 6 : (fromHover ? 0 : 4.5)))
        if invitation { playback.beginActivity(activity, source: source) }
        panel.contentView = hostingView(playback: playback, metrics: metrics, shaded: shaded)
        panel.contentView?.layoutSubtreeIfNeeded()
        self.panel = panel
        configureOutsideClicks(menuBar: playback.menuBar)
        closing = false
        if !playback.menuBar || !quickMenuOpen { panel.orderFrontRegardless() }

        task = Task { @MainActor [weak self] in
            let reduced = NSWorkspace.shared.accessibilityDisplayShouldReduceMotion
            // Give the hosting view its first collapsed frame before changing state.
            do { try await Task.sleep(nanoseconds: 40_000_000) } catch { return }
            withAnimation(reduced ? nil : .spring(response: 0.42, dampingFraction: 0.9)) {
                playback.expanded = true
            }
            do { try await Task.sleep(nanoseconds: 100_000_000) } catch { return }
            withAnimation(.easeOut(duration: reduced ? 0.12 : 0.20)) { playback.contentVisible = true }
            while self?.advancePresentation(playback) == true {
                do { try await Task.sleep(nanoseconds: 100_000_000) } catch { return }
            }
            guard !Task.isCancelled, self != nil else { return }
            self?.closing = true
            playback.sleeping = true
            if !reduced {
                do { try await Task.sleep(nanoseconds: 220_000_000) } catch { return }
            }
            // Content fades while the same surface closes; no empty-frame pause.
            withAnimation(.easeOut(duration: 0.12)) { playback.contentVisible = false }
            await NotchAnimationSpec.animateClosure(reduced: reduced) { playback.expanded = false }
            guard !Task.isCancelled else { return }
            // The measured cutout is a rectangle, not the hardware's exact curved path.
            // Fade the final software edge away before removing the hosting window.
            await NotchAnimationSpec.fadeOut(panel)
            if self?.panel === panel { self?.closePresentation() }
        }
        if !panel.isVisible && source == .automatic {
            closePresentation()
            return false
        }
        return panel.isVisible
    }

    private func hold(for seconds: TimeInterval) {
        holdUntil = ProcessInfo.processInfo.systemUptime + seconds
    }

    private func advancePresentation(_ playback: NotchPlayback) -> Bool {
        let keepUpdateAlive: Bool = {
            guard playback.updatePrompt, let state = playback.updater?.state else { return false }
            if case .downloading = state { return true }
            return false
        }()
        guard !requestedClose, canPresent(),
              ProcessInfo.processInfo.systemUptime < holdUntil || (hoverGate.active && !playback.blinkPrompt)
              || playback.session.running || contextMenuOpen || keepUpdateAlive else { return false }
        let duration = restDuration()
        if !playback.session.running, playback.configuredDuration != duration {
            playback.configuredDuration = duration
        }
        var session = playback.session
        let completedRest = session.tick()
        if session.phase != playback.session.phase, session.phase == .finished {
            playback.finishedPrompt = copyDeck.nextFinished()
            hold(for: 3)
        }
        if session.phase != playback.session.phase || session.remaining != playback.session.remaining {
            playback.session = session
        }
        if completedRest {
            if hapticEnabled(),
               session.activity == .lookingAway || session.activity == .closedEyes || session.activity == .combined || session.activity == .longBreak {
                HapticFeedback.playRestCompletePulse()
            }
            onRestComplete?(session.activity, playback.source)
        }
        return true
    }

    #if DEBUG
    static func verifyBackendPresentation() async {
        for seconds in [180, 300, 600] {
            let playback = NotchPlayback()
            playback.longBreakDurationProvider = { seconds }
            precondition(playback.beginActivity(.longBreak, source: .automatic) && playback.session.preparedDuration == 60)
            playback.session.cancel()
            precondition(playback.beginActivity(.longBreak, source: .manual) && playback.session.preparedDuration == seconds)
        }
        let presenter = NotchExperiment()
        presenter.placementProvider = { .menuBar }
        presenter.show(shaded: false, preferredScreen: nil, invitation: true, activity: .longBreak, source: .manual)
        guard let firstPanel = presenter.panel else { preconditionFailure("A display is required") }
        precondition(firstPanel.isVisible && presenter.isRestRunning)
        presenter.canPresentAutomatically = { false }
        presenter.suspendAutomaticPresentation()
        precondition(presenter.panel === firstPanel && presenter.isRestRunning)

        presenter.prepareForQuickMenu()
        precondition(!firstPanel.isVisible && presenter.isRestRunning)
        presenter.quickMenuDidClose()
        precondition(firstPanel.isVisible)
        presenter.dismissMenuBar()
        precondition(!firstPanel.isVisible && presenter.restoreHiddenRest() && firstPanel.isVisible)

        presenter.playback?.onLater?()
        presenter.show(shaded: false, preferredScreen: nil, invitation: true, activity: .closedEyes, source: .manual)
        precondition(presenter.panel === firstPanel && presenter.playback?.session.activity == .longBreak)
        let deadline = ProcessInfo.processInfo.systemUptime + 4
        while presenter.panel === firstPanel && ProcessInfo.processInfo.systemUptime < deadline {
            try? await Task.sleep(nanoseconds: 20_000_000)
        }
        precondition(presenter.playback?.session.activity == .closedEyes && presenter.isRestRunning)

        presenter.suspendPresentation()
        precondition(presenter.panel == nil && !presenter.isRestRunning)
        presenter.canPresentAutomatically = { true }
        precondition(presenter.show(shaded: false, preferredScreen: nil, invitation: true, activity: .longBreak, source: .automatic))
        precondition(presenter.isRestRunning && presenter.playback?.session.preparedDuration == 60)
        precondition(!presenter.show(shaded: false, preferredScreen: nil, invitation: true, activity: .closedEyes, source: .automatic))
        precondition(!presenter.showWaterReminder(shaded: false, preferredScreen: nil))
        presenter.canPresentAutomatically = { false }
        presenter.suspendAutomaticPresentation()
        precondition(presenter.panel == nil && !presenter.isRestRunning)

        presenter.startHovering(shaded: { false }, enabled: { false })
        presenter.show(shaded: false, preferredScreen: nil, invitation: true, activity: .combined, source: .manual)
        precondition(presenter.isRestRunning)
        presenter.stop()
        precondition(presenter.panel == nil && presenter.task == nil && presenter.hoverTimer == nil)
    }
    #endif
}

@MainActor final class OutsideClickMonitors {
    private var monitors: [Any] = []

    deinit { Self.remove(monitors) }

    func start(onOutside: @escaping () -> Void, keepLocalEvent: @escaping (NSEvent) -> Bool) {
        stop()
        let clicks: NSEvent.EventTypeMask = [.leftMouseDown, .rightMouseDown, .otherMouseDown]
        if let global = NSEvent.addGlobalMonitorForEvents(matching: clicks, handler: { _ in
            MainActor.assumeIsolated { onOutside() }
        }) { monitors.append(global) }
        if let local = NSEvent.addLocalMonitorForEvents(matching: clicks.union(.keyDown), handler: { event in
            let keep = MainActor.assumeIsolated { keepLocalEvent(event) }
            return keep ? event : nil
        }) { monitors.append(local) }
    }

    func stop() {
        Self.remove(monitors)
        monitors.removeAll()
    }

    private nonisolated static func remove(_ monitors: [Any]) {
        for monitor in monitors { NSEvent.removeMonitor(monitor) }
    }
}

private final class RestPanel: NSPanel {
    override var canBecomeKey: Bool { false }
    override var canBecomeMain: Bool { false }
}

struct NotchContextMenuState {
    let statusText: String
    let resumeTitle: String
    let isPaused: Bool
    let isStatusWarning: Bool
    let showsFullscreenPause: Bool
    let isFullscreenTemporarilyPaused: Bool
    var canPause: Bool = true
}

private final class RestHostingView<Content: View>: NSHostingView<Content>, NSMenuDelegate {
    var contextMenuStateProvider: (() -> NotchContextMenuState?)?
    var onPause: ((PauseDuration) -> Void)?
    var onResume: (() -> Void)?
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
            if !state.canPause {
                let disabledItem = NSMenuItem(title: state.statusText, action: nil, keyEquivalent: "")
                disabledItem.isEnabled = false
                let dotConfig = NSImage.SymbolConfiguration(pointSize: 9, weight: .regular)
                    .applying(.init(paletteColors: [.secondaryLabelColor]))
                disabledItem.image = NSImage(systemSymbolName: "circle.fill", accessibilityDescription: nil)?
                    .withSymbolConfiguration(dotConfig)
                menu.addItem(disabledItem)
            } else if state.isPaused {
                let resumeItem = makeActionItem(title: state.resumeTitle, symbol: "play.circle.fill", action: #selector(resumeFromMenu))
                let orangeConfig = NSImage.SymbolConfiguration(pointSize: 13, weight: .regular)
                    .applying(.init(paletteColors: [.systemOrange]))
                resumeItem.image = NSImage(systemSymbolName: "play.circle.fill", accessibilityDescription: nil)?
                    .withSymbolConfiguration(orangeConfig)
                menu.addItem(resumeItem)
            } else {
                let statusPauseItem = NSMenuItem(title: state.statusText, action: nil, keyEquivalent: "")
                statusPauseItem.isEnabled = true
                let dotColor: NSColor = state.isStatusWarning ? .systemOrange : .systemGreen
                let dotConfig = NSImage.SymbolConfiguration(pointSize: 9, weight: .regular)
                    .applying(.init(paletteColors: [dotColor]))
                statusPauseItem.image = NSImage(systemSymbolName: "circle.fill", accessibilityDescription: nil)?
                    .withSymbolConfiguration(dotConfig)
                statusPauseItem.submenu = buildPauseDurationMenu()
                menu.addItem(statusPauseItem)
            }
            menu.addItem(.separator())
        }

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
    private func buildPauseDurationMenu() -> NSMenu {
        let menu = NSMenu()
        menu.autoenablesItems = false
        menu.addItem(makeActionItem(title: PauseDuration.minutes30.title, symbol: PauseDuration.minutes30.systemImage, action: #selector(pause30MinutesFromMenu)))
        menu.addItem(makeActionItem(title: PauseDuration.hour1.title, symbol: PauseDuration.hour1.systemImage, action: #selector(pause1HourFromMenu)))
        menu.addItem(makeActionItem(title: PauseDuration.indefinite.title, symbol: PauseDuration.indefinite.systemImage, action: #selector(pauseIndefinitelyFromMenu)))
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
    @objc private func resumeFromMenu() { onResume?() }
    @objc private func pause30MinutesFromMenu() { onPause?(.minutes30) }
    @objc private func pause1HourFromMenu() { onPause?(.hour1) }
    @objc private func pauseIndefinitelyFromMenu() { onPause?(.indefinite) }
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

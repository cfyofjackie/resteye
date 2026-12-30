import AppKit
import SwiftUI
import Combine

// A single, shared outline keeps the flat and softly shaded versions aligned.
struct CatOutline: Shape {
    func path(in r: CGRect) -> Path {
        var p = Path()
        func pt(_ x: CGFloat, _ y: CGFloat) -> CGPoint { CGPoint(x: r.minX + x * r.width, y: r.minY + y * r.height) }
        p.move(to: pt(0.50, 0.95))
        p.addCurve(to: pt(0.045, 0.67), control1: pt(0.20, 0.95), control2: pt(0.045, 0.88))
        p.addCurve(to: pt(0.25, 0.07), control1: pt(0.045, 0.48), control2: pt(0.14, 0.07))
        p.addCurve(to: pt(0.50, 0.20), control1: pt(0.35, 0.07), control2: pt(0.41, 0.20))
        p.addCurve(to: pt(0.75, 0.07), control1: pt(0.59, 0.20), control2: pt(0.65, 0.07))
        p.addCurve(to: pt(0.955, 0.67), control1: pt(0.86, 0.07), control2: pt(0.955, 0.48))
        p.addCurve(to: pt(0.50, 0.95), control1: pt(0.955, 0.88), control2: pt(0.80, 0.95))
        p.closeSubpath()
        return p
    }
}

struct Face: Shape {
    var showsEyes = true
    var showsWhiskers = true
    var smile: CGFloat = 1
    var animatableData: CGFloat {
        get { smile }
        set { smile = newValue }
    }
    func path(in r: CGRect) -> Path {
        var p = Path()
        func pt(_ x: CGFloat, _ y: CGFloat) -> CGPoint { CGPoint(x: r.minX + x * r.width, y: r.minY + y * r.height) }
        for offset: CGFloat in showsEyes ? [0, 0.27] : [] {
            p.move(to: pt(0.28 + offset, 0.58))
            p.addCurve(to: pt(0.45 + offset, 0.58), control1: pt(0.32 + offset, 0.58 - 0.11 * smile), control2: pt(0.41 + offset, 0.58 - 0.11 * smile))
        }
        for (a,b,c,d) in [(0.15,0.55,0.21,0.58),(0.15,0.67,0.21,0.64),(0.79,0.58,0.85,0.55),(0.79,0.64,0.85,0.67)] as [(CGFloat,CGFloat,CGFloat,CGFloat)] {
            if showsWhiskers { p.move(to: pt(a,b)); p.addLine(to: pt(c,d)) }
        }
        return p
    }
}

struct CatView: View, Animatable {
    var shaded = false
    var eyeOpen: CGFloat = 0
    var gaze: CGFloat = 0
    var smile: CGFloat = 1
    var pointerOffset: CGSize?
    var animatableData: AnimatablePair<CGFloat, AnimatablePair<CGFloat, CGFloat>> {
        get { .init(eyeOpen, .init(gaze, smile)) }
        set { eyeOpen = newValue.first; gaze = newValue.second.first; smile = newValue.second.second }
    }
    var body: some View {
        GeometryReader { geo in
            ZStack {
                CatOutline().fill(shaded ? AnyShapeStyle(LinearGradient(colors: [Color(red: 1, green: 0.95, blue: 0.35), Color(red: 1, green: 0.79, blue: 0.02), Color(red: 1, green: 0.64, blue: 0.02)], startPoint: .topLeading, endPoint: .bottomTrailing)) : AnyShapeStyle(Color(red: 1, green: 0.88, blue: 0.02)))
                if shaded {
                    CatOutline().stroke(.orange.opacity(0.25), lineWidth: 1)
                    Ellipse().fill(.white.opacity(0.23)).frame(width: geo.size.width * 0.30, height: geo.size.height * 0.10).rotationEffect(.degrees(-35)).offset(x: -geo.size.width * 0.22, y: -geo.size.height * 0.20).blur(radius: 2)
                }
                Face(showsEyes: false).stroke(Color(red: 0.12, green: 0.11, blue: 0.09), style: StrokeStyle(lineWidth: max(1.5, geo.size.width * 0.032), lineCap: .round, lineJoin: .round))
                Face(showsWhiskers: false, smile: smile).stroke(Color(red: 0.12, green: 0.11, blue: 0.09), style: StrokeStyle(lineWidth: max(1.5, geo.size.width * 0.032), lineCap: .round))
                    .opacity(Double(1 - min(1, max(0, (eyeOpen - 0.06) / 0.08))))
                ForEach([0.365, 0.635], id: \.self) { x in
                    ZStack {
                        Ellipse().fill(.white)
                        MascotPupil(color: Color(white: 0.1), mascotSize: geo.size,
                                    gaze: gaze, pointerOffset: pointerOffset)
                    }
                    .frame(width: geo.size.width * 0.17, height: geo.size.height * 0.24)
                    .clipShape(CatEyeOpening(openness: eyeOpen, smile: smile))
                    .opacity(Double(min(1, max(0, (eyeOpen - 0.06) / 0.08))))
                    .position(x: geo.size.width * x, y: geo.size.height * 0.55)
                }
            }
        }.aspectRatio(1.2, contentMode: .fit)
    }
}

@MainActor final class MenuPopoverState: ObservableObject {
    @Published var showingPauseOptions = false
}

struct NativeStatusMenuHeaderView: View {
    @ObservedObject var model: ReminderModel

    var body: some View {
        HStack(spacing: 10) {
            ChosenMascot(kind: model.mascot, ink: model.dogInk, shaded: model.shaded, eyeOpen: (model.mascot == .bichon || model.mascot.isDogPack) ? 1 : 0)
                .frame(width: 40, height: 34)
            VStack(alignment: .leading, spacing: 2) {
                Text("休息一下")
                    .font(.system(size: 13, weight: .semibold))
                Text("陪伴角色 · \(model.mascot.title)")
                    .font(.system(size: 11.5))
                    .foregroundStyle(.secondary)
                    .lineLimit(1)
            }
            Spacer(minLength: 0)
        }
        .padding(.horizontal, 14)
        .padding(.vertical, 8)
        .frame(width: 242, height: 54, alignment: .leading)
    }
}

struct MenuView: View {
    @ObservedObject var model: ReminderModel
    @ObservedObject var themeStore: SettingsUIThemeStore
    @ObservedObject var popoverState: MenuPopoverState
    var openSettings: () -> Void
    @Environment(\.colorScheme) private var colorScheme
    @State private var hoveringStatus = false

    private var isGlass: Bool { themeStore.theme == .liquidGlass }

    private var canPauseReminders: Bool { model.hasEnabledScheduledReminder }

    private var statusDotColor: Color {
        if !canPauseReminders { return .secondary }
        if model.paused || model.screenPolicy.unavailable || model.fullscreenPolicy.suppressesAutomaticReminders || model.idlePolicy.isIdle {
            return .orange
        }
        return isGlass ? .green : Color(red: 0.92, green: 0.74, blue: 0.14)
    }

    private var dividerColor: Color {
        colorScheme == .dark ? Color.white.opacity(0.11) : Color.black.opacity(0.08)
    }

    var body: some View {
        VStack(alignment: .leading, spacing: 2) {
            if popoverState.showingPauseOptions && !model.paused && canPauseReminders {
                ForEach(PauseDuration.allCases, id: \.self) { duration in
                    MenuRowButton(
                        title: duration.title,
                        systemImage: duration.systemImage,
                        isGlass: isGlass
                    ) {
                        model.pause(for: duration)
                        popoverState.showingPauseOptions = false
                    }
                }
            } else {
                HStack(spacing: 10) {
                    ChosenMascot(kind: model.mascot, ink: model.dogInk, shaded: model.shaded, eyeOpen: (model.mascot == .bichon || model.mascot.isDogPack) ? 1 : 0)
                        .frame(width: 44, height: 38)
                    VStack(alignment: .leading, spacing: 3) {
                        Text("休息一下")
                            .font(.system(size: 13.5, weight: .semibold))
                        Button {
                            guard canPauseReminders else { return }
                            if model.paused {
                                model.resume()
                            } else {
                                popoverState.showingPauseOptions = true
                            }
                        } label: {
                            HStack(spacing: 5) {
                                if canPauseReminders && model.paused && hoveringStatus {
                                    Image(systemName: "play.fill")
                                        .font(.system(size: 8.5, weight: .bold))
                                        .foregroundStyle(.orange)
                                } else {
                                    Circle()
                                        .fill(statusDotColor)
                                        .frame(width: 6.5, height: 6.5)
                                }
                                Text(canPauseReminders && model.paused && hoveringStatus ? "点击继续提醒" : model.statusText)
                                    .font(.system(size: 11.5))
                                    .foregroundStyle(canPauseReminders && model.paused ? .primary : .secondary)
                                    .monospacedDigit()
                                    .lineLimit(1)
                                if canPauseReminders && !model.paused {
                                    Image(systemName: "chevron.right")
                                        .font(.system(size: 8.5, weight: .semibold))
                                        .foregroundStyle(.tertiary)
                                }
                            }
                            .padding(.horizontal, canPauseReminders ? 6 : 0)
                            .padding(.vertical, canPauseReminders ? 3 : 0)
                            .background(
                                Capsule(style: .continuous)
                                    .fill(canPauseReminders
                                        ? (hoveringStatus
                                            ? (colorScheme == .dark ? Color.white.opacity(0.12) : Color.black.opacity(0.075))
                                            : (model.paused
                                                ? Color.orange.opacity(colorScheme == .dark ? 0.14 : 0.10)
                                                : Color.primary.opacity(0.04)))
                                        : .clear)
                            )
                        }
                        .buttonStyle(.plain)
                        .disabled(!canPauseReminders)
                        .onHover { hoveringStatus = $0 }
                    }
                }
                .padding(.horizontal, 8)
                .padding(.top, 4)
                .padding(.bottom, 8)

                Rectangle()
                    .fill(dividerColor)
                    .frame(height: 0.75)
                    .padding(.horizontal, 6)
                    .padding(.vertical, 4)

                if model.fullscreenPolicy.isFullscreen && model.fullScreenRemindersEnabled {
                    MenuRowButton(
                        title: model.fullscreenPolicy.temporarilyPaused ? "恢复本次全屏提醒" : "本次全屏暂停提醒",
                        systemImage: model.fullscreenPolicy.temporarilyPaused ? "arrow.counterclockwise" : "rectangle.inset.filled",
                        isGlass: isGlass
                    ) {
                        model.toggleFullscreenPause()
                    }
                }

                MenuRowButton(title: "打开设置…", systemImage: "gearshape", isGlass: isGlass) {
                    openSettings()
                }

                Rectangle()
                    .fill(dividerColor)
                    .frame(height: 0.75)
                    .padding(.horizontal, 6)
                    .padding(.vertical, 4)

                MenuRowButton(title: "退出", systemImage: "power", isGlass: isGlass) {
                    NSApplication.shared.terminate(nil)
                }
            }
        }
        .padding(.horizontal, 8)
        .padding(.vertical, 10)
        .frame(width: 236)
        .background {
            if isGlass {
                GlassWindowBackdropView()
                    .ignoresSafeArea()
            } else {
                (colorScheme == .dark ? Color(white: 0.09) : Color(white: 0.99))
                    .ignoresSafeArea()
            }
        }
    }
}

private struct MenuRowButton: View {
    let title: String
    let systemImage: String
    let isGlass: Bool
    let action: () -> Void
    @State private var hovering = false

    var body: some View {
        Button(action: action) {
            HStack(spacing: 8) {
                Image(systemName: systemImage)
                    .font(.system(size: 12.5, weight: .medium))
                    .frame(width: 16)
                    .foregroundStyle(hovering ? .primary : .secondary)
                Text(title)
                    .font(.system(size: 12.5))
                    .foregroundStyle(.primary)
                Spacer(minLength: 0)
            }
            .padding(.horizontal, 8)
            .padding(.vertical, 6)
            .frame(maxWidth: .infinity, alignment: .leading)
            .contentShape(RoundedRectangle(cornerRadius: 8, style: .continuous))
        }
        .buttonStyle(MenuRowButtonStyle(hovering: hovering, isGlass: isGlass))
        .onHover { hovering = $0 }
    }
}

private struct MenuRowButtonStyle: ButtonStyle {
    let hovering: Bool
    let isGlass: Bool

    @ViewBuilder
    func makeBody(configuration: Configuration) -> some View {
        let highlighted = hovering || configuration.isPressed
        if isGlass, #available(macOS 26.0, *) {
            if highlighted {
                configuration.label
                    .background(
                        RoundedRectangle(cornerRadius: 8, style: .continuous)
                            .fill(Color.primary.opacity(configuration.isPressed ? 0.14 : 0.08))
                    )
                    .glassEffect(.regular.interactive(), in: RoundedRectangle(cornerRadius: 8, style: .continuous))
            } else {
                configuration.label
            }
        } else {
            configuration.label
                .background(
                    RoundedRectangle(cornerRadius: 7, style: .continuous)
                        .fill(configuration.isPressed ? Color.primary.opacity(0.14) : (hovering ? Color.primary.opacity(0.08) : .clear))
                )
        }
    }
}

@MainActor final class AppDelegate: NSObject, NSApplicationDelegate, NSPopoverDelegate, NSMenuDelegate, NSWindowDelegate {
    let model = ReminderModel(monitorScreen: !CommandLine.arguments.contains("--isolated-test"))
    let themeStore = SettingsUIThemeStore()
    let updater = AppUpdater()
    let popoverState = MenuPopoverState()
    let statusItem = NSStatusBar.system.statusItem(withLength: NSStatusItem.variableLength)
    let popover = NSPopover()
    var animationTimer: Timer?
    private let popoverClicks = OutsideClickMonitors()
    let notchExperiment = NotchExperiment()
    private var settingsWindow: NSWindow?
    private var onboardingWindow: NSWindow?
    private var onboardingPolicy = OnboardingPresentationPolicy()
    private var activeStatusMenu: NSMenu?
    private var modelObservers = Set<AnyCancellable>()
    func applicationDidFinishLaunching(_ notification: Notification) {
        NSApp.setActivationPolicy(.accessory)
        let needsOnboarding = CommandLine.arguments.contains("--show-onboarding") ||
            (!UserDefaults.standard.bool(forKey: "hasCompletedOnboarding") && !CommandLine.arguments.contains("--settings"))
        onboardingPolicy.isOnboardingActive = needsOnboarding
        if let button = statusItem.button {
            button.image = mascotImage(eyeHeight: 2)
            button.toolTip = Bundle.main.bundleIdentifier == "local.rest-eye.beta" ? "休息一下 · 测试版" : "休息一下"
            button.target = self; button.action = #selector(togglePopover)
            button.sendAction(on: [.leftMouseUp, .rightMouseUp])
        }
        model.$mascot
            .dropFirst()
            .receive(on: RunLoop.main)
            .sink { [weak self] _ in
                guard let self else { return }
                self.animationGeneration += 1
                self.statusItem.button?.image = self.mascotImage(eyeHeight: 2)
            }.store(in: &modelObservers)
        model.$showNotchShortcuts
            .sink { [weak self] visible in self?.notchExperiment.showNotchShortcuts = visible }
            .store(in: &modelObservers)
        model.$showMenuBarIcon
            .sink { [weak self] visible in self?.updateStatusItemVisibility(preference: visible) }
            .store(in: &modelObservers)
        animationTimer = Timer.scheduledTimer(withTimeInterval: 9, repeats: true) { [weak self] _ in
            MainActor.assumeIsolated { self?.animateCat() }
        }
        popover.behavior = .transient
        popover.delegate = self
        let menuController = NSHostingController(rootView: MenuView(model: model, themeStore: themeStore, popoverState: popoverState, openSettings: { [weak self] in self?.openSettings() }))
        menuController.sizingOptions = .preferredContentSize
        popover.contentViewController = menuController
        model.onDue = { [weak self] in
            guard let self, self.canShowScheduledReminder else { return false }
            return self.showRestActivity(.lookingAway, source: .automatic)
        }
        model.onClosedEyesDue = { [weak self] in
            guard let self, self.canShowScheduledReminder else { return false }
            return self.showRestActivity(.closedEyes, source: .automatic)
        }
        model.onStandUpDue = { [weak self] in
            guard let self, self.canShowScheduledReminder else { return false }
            return self.showRestActivity(.longBreak, source: .automatic)
        }
        model.onFullscreenSuppression = { [weak self] in self?.notchExperiment.suspendAutomaticPresentation() }
        model.onScreenUnavailable = { [weak self] in
            self?.notchExperiment.suspendPresentation()
            self?.popover.performClose(nil)
        }
        notchExperiment.canPresent = { [weak self] in
            guard let self else { return false }
            return self.onboardingPolicy.canPresent(screenUnavailable: self.model.screenPolicy.unavailable)
        }
        notchExperiment.canPresentAutomatically = { [weak self] in
            self?.model.fullscreenPolicy.suppressesAutomaticReminders == false
        }
        model.onBlinkDue = { [weak self] in
            guard let self, self.canShowScheduledReminder else { return false }
            return self.notchExperiment.showBlinkReminder(shaded: self.model.shaded, preferredScreen: self.statusItem.button?.window?.screen)
        }
        model.onWaterDue = { [weak self] in
            guard let self, self.canShowScheduledReminder else { return false }
            return self.notchExperiment.showWaterReminder(shaded: self.model.shaded, preferredScreen: self.statusItem.button?.window?.screen)
        }
        notchExperiment.onLater = { [weak self] in self?.model.snooze() }
        notchExperiment.onRestComplete = { [weak self] activity, source in
            self?.model.restCompleted(activity, source: source)
        }
        notchExperiment.longBreakDuration = { [weak self] in (self?.model.longBreakMinutes ?? 5) * 60 }
        notchExperiment.contextMenuStateProvider = { [weak self] in
            guard let self else {
                return NotchContextMenuState(statusText: "休息一下", resumeTitle: "继续提醒", isPaused: false, isStatusWarning: false,
                                             showsFullscreenPause: false, isFullscreenTemporarilyPaused: false)
            }
            self.model.refreshFullscreen()
            let warning = self.model.paused || self.model.screenPolicy.unavailable || self.model.fullscreenPolicy.suppressesAutomaticReminders || self.model.idlePolicy.isIdle
            return NotchContextMenuState(
                statusText: self.model.statusText,
                resumeTitle: self.model.resumeActionTitle,
                isPaused: self.model.paused,
                isStatusWarning: warning,
                showsFullscreenPause: self.model.fullscreenPolicy.isFullscreen && self.model.fullScreenRemindersEnabled,
                isFullscreenTemporarilyPaused: self.model.fullscreenPolicy.temporarilyPaused,
                canPause: self.model.hasEnabledScheduledReminder
            )
        }
        notchExperiment.onPause = { [weak self] duration in self?.model.pause(for: duration) }
        notchExperiment.onResume = { [weak self] in self?.model.resume() }
        notchExperiment.onToggleFullscreenPause = { [weak self] in self?.model.toggleFullscreenPause() }
        notchExperiment.onOpenSettings = { [weak self] in self?.openSettings() }
        notchExperiment.onQuit = { NSApp.terminate(nil) }
        notchExperiment.updater = updater
        updater.onUpdateDiscovered = { [weak self] _ in
            guard let self, !self.notchExperiment.isRestRunning else { return }
            self.notchExperiment.showUpdatePrompt(shaded: self.model.shaded, preferredScreen: self.statusItem.button?.window?.screen)
        }
        updater.onUpdateReadyToRestart = { [weak self] _ in
            guard let self, !self.notchExperiment.isRestRunning else { return }
            self.notchExperiment.showUpdatePrompt(shaded: self.model.shaded, preferredScreen: self.statusItem.button?.window?.screen)
        }
        let isAutomatedCheck = CommandLine.arguments.contains("--isolated-test")
            || CommandLine.arguments.contains("--verify-backend-presentation")
            || CommandLine.arguments.contains("--verify-screen-availability")
            || CommandLine.arguments.contains("--verify-quick-menu")
            || CommandLine.arguments.contains("--verify-onboarding")
        if !isAutomatedCheck {
            updater.startAutomaticChecks()
        }
        notchExperiment.restDuration = { [weak self] in self?.model.restDuration ?? 20 }
        notchExperiment.closedEyesDuration = { [weak self] in self?.model.closedEyesDuration ?? 10 }
        notchExperiment.hapticEnabled = { [weak self] in self?.model.hapticOnRestComplete ?? true }
        notchExperiment.restActivity = { [weak self] in self?.model.restActivity.resolve() ?? .lookingAway }
        notchExperiment.placementProvider = { [weak self] in
            guard let self else { return .notch }
            let activeScreen = NSScreen.screens.first(where: { $0.frame.contains(NSEvent.mouseLocation) })
                ?? self.statusItem.button?.window?.screen
                ?? NSScreen.main
            let hasNotch = (activeScreen?.safeAreaInsets.top ?? 0) > 0
            return ReminderPlacement.effective(
                preferred: self.model.placement,
                autoSwitchOnExternalDisplay: self.model.autoSwitchOnExternalDisplay,
                activeScreenHasNotch: hasNotch
            )
        }
        notchExperiment.mascotProvider = { [weak self] in (self?.model.mascot ?? .cat, self?.model.dogInk ?? .monochrome) }
        notchExperiment.menuBarAnchor = { [weak self] in
            guard let self, self.statusItem.isVisible, let button = self.statusItem.button, let window = button.window else { return nil }
            return (window.convertToScreen(button.convert(button.bounds, to: nil)), window.screen)
        }
        if !CommandLine.arguments.contains("--isolated-test") {
            notchExperiment.startHovering(shaded: { [weak self] in self?.model.shaded ?? false }, enabled: { [weak self] in
                guard let self = self else { return false }
                return self.model.hoverEnabled && !self.popover.isShown && !self.model.screenPolicy.unavailable && !self.model.fullscreenPolicy.suppressesAutomaticReminders
            })
        }
        if CommandLine.arguments.contains("--preview-notch") {
            DispatchQueue.main.asyncAfter(deadline: .now() + 1) { [weak self] in self?.showNotchPeek() }
        }
        if CommandLine.arguments.contains("--preview-rest") {
            DispatchQueue.main.asyncAfter(deadline: .now() + 1) { [weak self] in self?.showReminder() }
        }
        if CommandLine.arguments.contains("--preview-closed-eyes") {
            DispatchQueue.main.asyncAfter(deadline: .now() + 1) { [weak self] in self?.showClosedEyes() }
        }
        if CommandLine.arguments.contains("--preview-combined") || CommandLine.arguments.contains("--preview-long-break") {
            DispatchQueue.main.asyncAfter(deadline: .now() + 1) { [weak self] in
                self?.showRestActivity(CommandLine.arguments.contains("--preview-combined") ? .combined : .longBreak)
            }
        }
        if CommandLine.arguments.contains("--preview-menu") {
            DispatchQueue.main.asyncAfter(deadline: .now() + 1) { [weak self] in self?.togglePopover() }
        }
        if CommandLine.arguments.contains("--settings") {
            if CommandLine.arguments.contains("--trace-fullscreen") {
                DispatchQueue.main.asyncAfter(deadline: .now() + 2) { [weak self] in self?.openSettings() }
            } else { openSettings() }
        }
        if needsOnboarding { openOnboarding() }
        if CommandLine.arguments.contains("--preview-blink") {
            DispatchQueue.main.asyncAfter(deadline: .now() + 1) { [weak self] in self?.previewBlinkReminder() }
        }
        #if DEBUG
        if CommandLine.arguments.contains("--verify-onboarding") {
            let completedBefore = UserDefaults.standard.bool(forKey: "hasCompletedOnboarding")
            let preference = model.showMenuBarIcon
            openOnboarding()
            precondition(onboardingPolicy.isOnboardingActive && !statusItem.isVisible)
            notchExperiment.canPresentAutomatically = { true }
            precondition(!showRestActivity(.lookingAway, source: .automatic))
            precondition(!showRestActivity(.closedEyes, source: .manual))
            precondition(!notchExperiment.showWaterReminder(shaded: false, preferredScreen: nil))
            precondition(notchExperiment.panel == nil)
            guard let window = onboardingWindow else { preconditionFailure("Missing onboarding window") }
            window.performClose(nil)
            let hasNotch = NSScreen.screens.contains { $0.safeAreaInsets.top > 0 }
            precondition(!onboardingPolicy.isOnboardingActive && onboardingWindow == nil)
            precondition(statusItem.isVisible == (preference || !hasNotch))
            precondition(UserDefaults.standard.bool(forKey: "hasCompletedOnboarding") == completedBefore)
            print("PASS: onboarding blocks rest and light prompts, red close restores menu visibility without completing onboarding")
            fflush(stdout)
            NSApp.terminate(nil)
            return
        }
        if CommandLine.arguments.contains("--verify-backend-presentation") {
            let preference = model.showMenuBarIcon
            updateStatusItemVisibility(preference: false)
            let hasNotch = NSScreen.screens.contains { $0.safeAreaInsets.top > 0 }
            precondition(statusItem.isVisible == !hasNotch && model.showMenuBarIcon == preference)
            updateStatusItemVisibility(preference: preference)
            Task { @MainActor in
                await NotchExperiment.verifyBackendPresentation()
                print("PASS: menu fallback, fullscreen policy, quick-menu and outside-click recovery, close-request handoff")
                fflush(stdout)
                NSApp.terminate(nil)
            }
        }
        if CommandLine.arguments.contains("--verify-screen-availability") {
            // Exercise the real presenter using in-process state changes only.
            // Never lock the user's screen or broadcast synthetic system events.
            DispatchQueue.main.asyncAfter(deadline: .now() + 0.3) { [weak self] in
                guard let self else { return }
                self.showClosedEyes()
                DispatchQueue.main.asyncAfter(deadline: .now() + 0.5) {
                    let wasVisible = self.notchExperiment.panel?.isVisible == true
                    self.model.updateScreenAvailability(ScreenAvailabilityState(screenLocked: true))
                    let hidden = self.notchExperiment.panel?.isVisible != true
                    self.showClosedEyes()
                    let stayedHidden = self.notchExperiment.panel?.isVisible != true
                    self.model.updateScreenAvailability(ScreenAvailabilityState())
                    let fresh = self.model.remaining == self.model.interval * 60
                        && self.model.blinkRemaining == self.model.blinkInterval * 60
                    let passed = wasVisible && hidden && stayedHidden && fresh
                    print("Screen availability presentation: \(passed ? "PASS" : "FAIL") — active card withdrawn, blocked reopening, fresh timers")
                    fflush(stdout)
                    exit(passed ? 0 : 1)
                }
            }
        }
        if CommandLine.arguments.contains("--verify-quick-menu") {
            // Reproduce a hover-opened cat followed by the icon's single click action.
            // Override only the presenter, without changing the user's saved preference.
            notchExperiment.placementProvider = { .menuBar }
            DispatchQueue.main.asyncAfter(deadline: .now() + 0.5) { [weak self] in
                guard let self = self else { return }
                self.showNotchPeek()
                DispatchQueue.main.asyncAfter(deadline: .now() + 0.6) {
                    let wasVisible = self.notchExperiment.panel?.isVisible == true
                    self.togglePopover()
                    DispatchQueue.main.asyncAfter(deadline: .now() + 0.5) {
                        let passed = wasVisible && self.popover.isShown && self.notchExperiment.panel?.isVisible != true
                        print("Quick-menu integration: \(passed ? "PASS" : "FAIL") — hover card withdrawn, one action opened quick menu, no reopening")
                        fflush(stdout)
                        exit(passed ? 0 : 1)
                    }
                }
            }
        }
        #endif
    }

    func applicationDidChangeScreenParameters(_ notification: Notification) {
        updateStatusItemVisibility(preference: model.showMenuBarIcon)
    }

    private func updateStatusItemVisibility(preference: Bool) {
        let hasNotch = NSScreen.screens.contains { $0.safeAreaInsets.top > 0 }
        let visible = onboardingPolicy.showsStatusItem(preference: preference, hasNotch: hasNotch)
        statusItem.isVisible = visible
        if !visible { popover.performClose(nil) }
    }

    func applicationWillTerminate(_ notification: Notification) {
        animationTimer?.invalidate()
        animationTimer = nil
        animationGeneration += 1
        popoverClicks.stop()
        modelObservers.removeAll()
        updater.stop()
        notchExperiment.stop()
        model.stop()
    }

    func mascotImage(eyeHeight: CGFloat, lift: CGFloat = 0, angle: CGFloat = 0) -> NSImage {
        guard model.mascot != .cat else { return catImage(eyeHeight: eyeHeight, lift: lift, angle: angle) }
        let isBeagle = model.mascot == .beagleConcept
        let isDogPack = model.mascot.isDogPack
        let mono = !isBeagle && !isDogPack && model.dogInk == .monochrome
        let ink: Color = mono ? .black : Color(red: 0.12, green: 0.11, blue: 0.09)
        let eyeOpen = model.mascot == .golden ? CGFloat(0) : min(1, max(0, eyeHeight / 2))
        let smile = min(1, max(0, eyeHeight / 2))
        let view = Group {
            if isBeagle {
                BeagleView(eyeOpen: 0, smile: smile)
            } else if isDogPack {
                DogPackView(kind: model.mascot, eyeOpen: eyeOpen, smile: smile)
            } else {
                DogView(kind: model.mascot, color: ink, yellowFill: !mono, eyeOpen: eyeOpen, smile: smile)
            }
        }.frame(width: 24, height: 20).rotationEffect(.degrees(angle)).offset(y: -lift)
        let renderer = ImageRenderer(content: view)
        renderer.scale = NSScreen.main?.backingScaleFactor ?? 2
        let image = renderer.nsImage ?? NSImage(size: NSSize(width: 24, height: 20))
        image.isTemplate = mono
        return image
    }
    func catImage(eyeHeight: CGFloat, lift: CGFloat = 0, angle: CGFloat = 0) -> NSImage {
            let image = NSImage(size: NSSize(width: 24, height: 20), flipped: false) { rect in
                NSGraphicsContext.saveGraphicsState()
                let transform = NSAffineTransform()
                transform.translateX(by: 12, yBy: 9 + lift)
                transform.rotate(byDegrees: angle)
                transform.translateX(by: -12, yBy: -9)
                transform.concat()
                let shape = NSBezierPath()
                shape.move(to: NSPoint(x: 3, y: 6)); shape.curve(to: NSPoint(x: 7, y: 18), controlPoint1: NSPoint(x: 3, y: 10), controlPoint2: NSPoint(x: 5, y: 18))
                shape.curve(to: NSPoint(x: 12, y: 15), controlPoint1: NSPoint(x: 9, y: 19), controlPoint2: NSPoint(x: 10, y: 15))
                shape.curve(to: NSPoint(x: 17, y: 18), controlPoint1: NSPoint(x: 14, y: 15), controlPoint2: NSPoint(x: 15, y: 19))
                shape.curve(to: NSPoint(x: 21, y: 6), controlPoint1: NSPoint(x: 19, y: 18), controlPoint2: NSPoint(x: 21, y: 10))
                shape.curve(to: NSPoint(x: 3, y: 6), controlPoint1: NSPoint(x: 22, y: 0), controlPoint2: NSPoint(x: 2, y: 0))
                shape.close(); NSColor(calibratedRed: 1, green: 0.86, blue: 0.02, alpha: 1).setFill(); shape.fill()
                NSColor(calibratedWhite: 0.12, alpha: 1).setStroke()
                let face = NSBezierPath()
                face.lineWidth = 1.6
                face.lineCapStyle = .round
                face.move(to: NSPoint(x: 6.8, y: 7.6))
                face.curve(to: NSPoint(x: 10.2, y: 7.6), controlPoint1: NSPoint(x: 7.5, y: 7.6 + eyeHeight), controlPoint2: NSPoint(x: 9.5, y: 7.6 + eyeHeight))
                face.move(to: NSPoint(x: 13.8, y: 7.6))
                face.curve(to: NSPoint(x: 17.2, y: 7.6), controlPoint1: NSPoint(x: 14.5, y: 7.6 + eyeHeight), controlPoint2: NSPoint(x: 16.5, y: 7.6 + eyeHeight))
                face.stroke()
                NSGraphicsContext.restoreGraphicsState()
                return true
            }
            image.isTemplate = false
            return image
    }
    var animationGeneration = 0
    func applicationShouldHandleReopen(_ sender: NSApplication, hasVisibleWindows flag: Bool) -> Bool {
        if !flag { openSettings() }
        return true
    }
    func animateCat() {
        guard statusItem.isVisible, !NSWorkspace.shared.accessibilityDisplayShouldReduceMotion else { return }
        animationGeneration += 1
        let generation = animationGeneration
        // Each sequence starts from the resting pose and supersedes earlier frames.
        let frames: [(CGFloat, CGFloat, CGFloat)]
        let frameDuration: Double
        switch model.animationStyle {
        case 1:
            frames = [(2,0,0), (1.3,-0.5,0), (2,0.5,0), (2,1.2,0), (2,0.5,0), (1.3,-0.5,0), (2,0,0), (2,0.5,0), (2,0,0)]
            frameDuration = 0.10
        case 2:
            frames = [(2,0,0), (2,0,-5), (2,0,-9), (2,0,-4), (2,0,0), (2,0,5), (2,0,9), (2,0,4), (2,0,0)]
            frameDuration = 0.11
        default:
            frames = [(2,0,0), (1,0,0), (0,0,0), (0,0,0), (1,0,0), (2,0,0), (2,0,0), (1,0,0), (0,0,0), (1,0,0), (2,0,0)]
            frameDuration = 0.09
        }
        for (index, frame) in frames.enumerated() {
            DispatchQueue.main.asyncAfter(deadline: .now() + Double(index) * frameDuration) { [weak self] in
                guard let self = self else { return }
                guard self.animationGeneration == generation else { return }
                self.statusItem.button?.image = self.mascotImage(eyeHeight: frame.0, lift: frame.1, angle: frame.2)
            }
        }
    }
    @objc func togglePopover() {
        guard statusItem.isVisible, let button = statusItem.button else { return }
        model.refreshFullscreen()
        if popover.isShown {
            popover.performClose(nil)
            return
        }
        guard !notchExperiment.restoreHiddenRest() else { return }
        notchExperiment.prepareForQuickMenu()
        if themeStore.theme == .liquidGlass && !CommandLine.arguments.contains("--verify-quick-menu") {
            presentNativeStatusMenu(from: button)
        } else {
            popover.show(relativeTo: button.bounds, of: button, preferredEdge: .minY)
        }
    }

    private func presentNativeStatusMenu(from button: NSStatusBarButton) {
        let menu = NSMenu()
        menu.autoenablesItems = false
        menu.delegate = self

        let headerView = NSHostingView(rootView: NativeStatusMenuHeaderView(model: model))
        headerView.frame = NSRect(x: 0, y: 0, width: 242, height: 54)
        let headerItem = NSMenuItem()
        headerItem.view = headerView
        menu.addItem(headerItem)
        menu.addItem(.separator())

        if !model.hasEnabledScheduledReminder {
            let disabledItem = NSMenuItem(title: model.statusText, action: nil, keyEquivalent: "")
            disabledItem.isEnabled = false
            let dotConfig = NSImage.SymbolConfiguration(pointSize: 9, weight: .regular)
                .applying(.init(paletteColors: [.secondaryLabelColor]))
            disabledItem.image = NSImage(systemSymbolName: "circle.fill", accessibilityDescription: nil)?
                .withSymbolConfiguration(dotConfig)
            menu.addItem(disabledItem)
        } else if model.paused {
            let resumeItem = makeStatusMenuActionItem(title: model.resumeActionTitle, symbol: "play.circle.fill", action: #selector(resumeFromStatusMenu))
            let orangeConfig = NSImage.SymbolConfiguration(pointSize: 13, weight: .regular)
                .applying(.init(paletteColors: [.systemOrange]))
            resumeItem.image = NSImage(systemSymbolName: "play.circle.fill", accessibilityDescription: nil)?
                .withSymbolConfiguration(orangeConfig)
            menu.addItem(resumeItem)
        } else {
            let statusPauseItem = NSMenuItem(title: model.statusText, action: nil, keyEquivalent: "")
            statusPauseItem.isEnabled = true
            let warning = model.screenPolicy.unavailable || model.fullscreenPolicy.suppressesAutomaticReminders || model.idlePolicy.isIdle
            let dotColor: NSColor = warning ? .systemOrange : .systemGreen
            let dotConfig = NSImage.SymbolConfiguration(pointSize: 9, weight: .regular)
                .applying(.init(paletteColors: [dotColor]))
            statusPauseItem.image = NSImage(systemSymbolName: "circle.fill", accessibilityDescription: nil)?
                .withSymbolConfiguration(dotConfig)
            let submenu = NSMenu()
            submenu.autoenablesItems = false
            submenu.addItem(makeStatusMenuActionItem(title: PauseDuration.minutes30.title, symbol: PauseDuration.minutes30.systemImage, action: #selector(pause30MinutesFromStatusMenu)))
            submenu.addItem(makeStatusMenuActionItem(title: PauseDuration.hour1.title, symbol: PauseDuration.hour1.systemImage, action: #selector(pause1HourFromStatusMenu)))
            submenu.addItem(makeStatusMenuActionItem(title: PauseDuration.indefinite.title, symbol: PauseDuration.indefinite.systemImage, action: #selector(pauseIndefinitelyFromStatusMenu)))
            statusPauseItem.submenu = submenu
            menu.addItem(statusPauseItem)
        }

        if model.fullscreenPolicy.isFullscreen && model.fullScreenRemindersEnabled {
            let title = model.fullscreenPolicy.temporarilyPaused ? "恢复本次全屏提醒" : "本次全屏暂停提醒"
            let icon = model.fullscreenPolicy.temporarilyPaused ? "arrow.counterclockwise" : "rectangle.inset.filled"
            menu.addItem(makeStatusMenuActionItem(title: title, symbol: icon, action: #selector(toggleFullscreenPauseFromStatusMenu)))
        }

        menu.addItem(makeStatusMenuActionItem(title: "打开设置…", symbol: "gearshape", action: #selector(openSettingsFromStatusMenu)))
        menu.addItem(.separator())
        menu.addItem(makeStatusMenuActionItem(title: "退出休息一下", symbol: "power", action: #selector(quitFromStatusMenu)))

        activeStatusMenu = menu
        statusItem.menu = menu
        button.performClick(nil)
    }

    private func makeStatusMenuActionItem(title: String, symbol: String, action: Selector) -> NSMenuItem {
        let item = NSMenuItem(title: title, action: action, keyEquivalent: "")
        item.target = self
        item.isEnabled = true
        item.image = NSImage(systemSymbolName: symbol, accessibilityDescription: nil)
        return item
    }

    func menuDidClose(_ menu: NSMenu) {
        // Defer clearing statusItem.menu until after AppKit finishes dispatching the selected item's action.
        DispatchQueue.main.async { [weak self] in
            guard let self else { return }
            if self.statusItem.menu === menu {
                self.statusItem.menu = nil
            }
            if self.activeStatusMenu === menu {
                self.activeStatusMenu = nil
            }
        }
        notchExperiment.quickMenuDidClose()
    }

    @objc private func resumeFromStatusMenu() { model.resume() }
    @objc private func pause30MinutesFromStatusMenu() { model.pause(for: .minutes30) }
    @objc private func pause1HourFromStatusMenu() { model.pause(for: .hour1) }
    @objc private func pauseIndefinitelyFromStatusMenu() { model.pause(for: .indefinite) }
    @objc private func toggleFullscreenPauseFromStatusMenu() { model.toggleFullscreenPause() }
    @objc private func openSettingsFromStatusMenu() { openSettings() }
    @objc private func quitFromStatusMenu() { NSApp.terminate(nil) }
    func popoverDidShow(_ notification: Notification) {
        if CommandLine.arguments.contains("--preview-menu") { print("RestEye settings: shown"); fflush(stdout) }
        popoverClicks.start(
            onOutside: { [weak self] in self?.popover.performClose(nil) },
            keepLocalEvent: { [weak self] event in
                guard let self = self, self.popover.isShown else { return true }
                // Let a Picker's native menu handle its own click and Escape first.
                if event.window?.level == .popUpMenu { return true }
                if event.type == .keyDown {
                    if event.keyCode == 53 { self.popover.performClose(nil); return false }
                    return true
                }
                let point = NSEvent.mouseLocation
                if let window = self.popover.contentViewController?.view.window, window.frame.contains(point) { return true }
                // The status button owns its toggle on mouse-up; do not close and reopen it.
                if let button = self.statusItem.button, let window = button.window,
                   window.convertToScreen(button.convert(button.bounds, to: nil)).contains(point) { return true }
                self.popover.performClose(nil)
                return true
            }
        )
    }
    func popoverDidClose(_ notification: Notification) {
        popoverClicks.stop()
        popoverState.showingPauseOptions = false
        notchExperiment.quickMenuDidClose()
        if CommandLine.arguments.contains("--preview-menu") { print("RestEye settings: closed"); fflush(stdout) }
    }
    private var canShowScheduledReminder: Bool {
        !CommandLine.arguments.contains("--isolated-test") && !popover.isShown && settingsWindow?.isKeyWindow != true
    }

    func showReminder() {
        notchExperiment.show(shaded: model.shaded, preferredScreen: statusItem.button?.window?.screen, invitation: true, source: .manual)
    }
    func showClosedEyes() { showRestActivity(.closedEyes) }
    func showRestActivity(_ activity: EyeRestActivity) {
        _ = showRestActivity(activity, source: .manual)
    }
    private func showRestActivity(_ activity: EyeRestActivity, source: RestTriggerSource) -> Bool {
        notchExperiment.show(shaded: model.shaded, preferredScreen: statusItem.button?.window?.screen,
                             invitation: true, activity: activity, source: source)
    }
    private func previewBlinkReminder() {
        notchExperiment.previewBlinkReminder(shaded: model.shaded, preferredScreen: statusItem.button?.window?.screen)
    }
    func openOnboarding() {
        onboardingPolicy.isOnboardingActive = true
        updateStatusItemVisibility(preference: model.showMenuBarIcon)
        notchExperiment.suspendPresentation()
        if onboardingWindow == nil {
            let window = NSWindow(
                contentRect: NSRect(x: 0, y: 0, width: 496, height: 616),
                styleMask: [.titled, .closable, .fullSizeContentView],
                backing: .buffered,
                defer: false
            )
            window.title = ""
            window.titleVisibility = .hidden
            window.titlebarAppearsTransparent = true
            window.isOpaque = false
            window.backgroundColor = .clear
            window.isMovableByWindowBackground = true
            window.isReleasedWhenClosed = false
            window.center()
            window.delegate = self
            window.contentView = NSHostingView(rootView: OnboardingView(model: model, themeStore: themeStore) { [weak self, weak window] in
                guard let self, let window, self.onboardingWindow === window, self.onboardingPolicy.isOnboardingActive else { return }
                self.onboardingPolicy.isOnboardingActive = false
                UserDefaults.standard.set(true, forKey: "hasCompletedOnboarding")
                self.statusItem.button?.image = self.mascotImage(eyeHeight: 2)
                self.updateStatusItemVisibility(preference: self.model.showMenuBarIcon)
                self.onboardingWindow?.orderOut(nil)
                self.showNotchPeek()
            })
            onboardingWindow = window
        }
        NSApp.activate(ignoringOtherApps: true)
        onboardingWindow?.makeKeyAndOrderFront(nil)
    }

    func windowWillClose(_ notification: Notification) {
        guard let window = notification.object as? NSWindow, window === onboardingWindow else { return }
        onboardingWindow = nil
        onboardingPolicy.isOnboardingActive = false
        updateStatusItemVisibility(preference: model.showMenuBarIcon)
    }

    func openSettings() {
        popover.performClose(nil)
        if settingsWindow == nil {
            let window = RestSettingsWindow(
                contentRect: NSRect(x: 0, y: 0, width: 548, height: 655),
                styleMask: [.titled, .closable, .miniaturizable, .fullSizeContentView],
                backing: .buffered,
                defer: false
            )
            window.title = Bundle.main.bundleIdentifier == "local.rest-eye.beta" ? "休息一下 · 测试版设置" : "休息一下 · 设置"
            window.titlebarAppearsTransparent = true
            window.isOpaque = false
            window.backgroundColor = .clear
            window.hasShadow = true
            window.isReleasedWhenClosed = false
            window.contentView = NSHostingView(rootView: RestSettingsView(model: model, themeStore: themeStore, updater: updater, previewLongBreak: { [weak self] in self?.showRestActivity(.longBreak) }))
            window.center()
            settingsWindow = window
        }
        NSApp.activate(ignoringOtherApps: true)
        settingsWindow?.makeKeyAndOrderFront(nil)
    }
    func showNotchPeek() {
        notchExperiment.show(shaded: model.shaded, preferredScreen: statusItem.button?.window?.screen)
    }

}

MainActor.assumeIsolated {
    let app = NSApplication.shared
    #if DEBUG
    if CommandLine.arguments.contains("--render-dog-pack") {
        let pack: [MascotKind] = CommandLine.arguments.contains("--animals")
            ? [.elephant, .redPanda, .fox, .chick, .koala, .giantPanda, .deer, .tiger, .lion]
            : [.golden, .corgi, .husky, .frenchie, .poodle, .akita, .pug, .dalmatian, .borderCollie]
        let outName = CommandLine.arguments.contains("--animals") ? "animal-pack-preview.png" : "dog-pack-preview.png"
        let view = VStack(spacing: 18) {
            ForEach(0..<3, id: \.self) { row in
                HStack(spacing: 24) {
                    ForEach(0..<3, id: \.self) { col in
                        let kind = pack[row * 3 + col]
                        VStack(spacing: 8) {
                            HStack(spacing: 10) {
                                ChosenMascot(kind: kind, ink: .color, shaded: false, eyeOpen: 1, forceDarkSurface: true).frame(width: 96, height: 80)
                                ChosenMascot(kind: kind, ink: .color, shaded: false, eyeOpen: 0, forceDarkSurface: true).frame(width: 72, height: 60)
                                ChosenMascot(kind: kind, ink: .color, shaded: false, eyeOpen: 1, forceDarkSurface: true).frame(width: 24, height: 20)
                            }
                            Text(kind.title)
                                .font(.system(size: 13, weight: .semibold))
                                .foregroundStyle(.white.opacity(0.9))
                        }
                        .padding(12)
                        .background(Color(white: 0.05), in: RoundedRectangle(cornerRadius: 12))
                    }
                }
            }
        }
        .padding(20)
        .background(Color.black)
        try? FileManager.default.createDirectory(atPath: ".build/verification", withIntermediateDirectories: true)
        let renderer = ImageRenderer(content: view)
        renderer.scale = 2
        if let cg = renderer.cgImage {
            try! NSBitmapImageRep(cgImage: cg).representation(using: .png, properties: [:])!
                .write(to: URL(fileURLWithPath: ".build/verification/\(outName)"))
        }
        exit(0)
    }
    if CommandLine.arguments.contains("--render-dog-fixtures") {
        let view = VStack(spacing: 20) {
            ForEach([MascotKind.golden, .beagleConcept, .bichon]) { kind in
                HStack(spacing: 20) {
                    ForEach(DogInk.allCases) { ink in
                        ForEach([false, true], id: \.self) { dark in
                            VStack {
                                HStack {
                                    ChosenMascot(kind: kind, ink: ink, shaded: false, eyeOpen: 1, forceDarkSurface: dark).frame(width: 84, height: 70)
                                    ChosenMascot(kind: kind, ink: ink, shaded: false, eyeOpen: 0, forceDarkSurface: dark).frame(width: 84, height: 70)
                                    ChosenMascot(kind: kind, ink: ink, shaded: false, eyeOpen: 1, forceDarkSurface: dark).frame(width: 24, height: 20)
                                }
                            }.padding(10).background(dark ? Color.black : Color.white)
                                .environment(\.colorScheme, dark ? .dark : .light)
                        }
                    }
                }
            }
        }.padding(16).background(Color.gray)
        let renderer = ImageRenderer(content: view)
        renderer.scale = 2
        if let cg = renderer.cgImage {
            try! NSBitmapImageRep(cgImage: cg).representation(using: .png, properties: [:])!
                .write(to: URL(fileURLWithPath: ".build/verification/dog-fixtures.png"))
        }
        let metrics = NotchMetrics(width: 180, height: 32)
        for kind in [MascotKind.golden, .beagleConcept, .bichon] {
            let playback = NotchPlayback()
            playback.expanded = true; playback.contentVisible = true; playback.restMode = true
            let stage = ImageRenderer(content: NotchExperimentView(playback: playback, metrics: metrics, shaded: false, mascot: kind, dogInk: .monochrome))
            stage.scale = 2
            if let cg = stage.cgImage {
                try! NSBitmapImageRep(cgImage: cg).representation(using: .png, properties: [:])!
                    .write(to: URL(fileURLWithPath: ".build/verification/dog-stage-\(kind.rawValue).png"))
            }
        }
        exit(0)
    }
    if CommandLine.arguments.contains("--render-notch-fixtures") {
        let eyes = ImageRenderer(content: HStack(spacing: 16) {
            ForEach([CGFloat(0), 0.05, 0.15, 0.35, 0.65, 1], id: \.self) { openness in
                VStack(spacing: 8) {
                    CatView(eyeOpen: openness, smile: 0.7).frame(width: 100, height: 84)
                    Text(String(format: "%.2f", Double(openness)))
                        .font(.system(size: 12)).foregroundStyle(.white)
                }
            }
        }.padding(20).background(.black))
        eyes.scale = 2
        if let cg = eyes.cgImage {
            try! NSBitmapImageRep(cgImage: cg).representation(using: .png, properties: [:])!
                .write(to: URL(fileURLWithPath: ".build/verification/mascot-eyelids-polished.png"))
        }
        let metrics = NotchMetrics(width: 180, height: 32)
        for expanded in [false, true] {
            let playback = NotchPlayback()
            playback.expanded = expanded
            playback.contentVisible = expanded
            let renderer = ImageRenderer(content: NotchExperimentView(playback: playback, metrics: metrics, shaded: false).background(Color(white: 0.9)))
            renderer.scale = 2
            if let image = renderer.cgImage {
                let bitmap = NSBitmapImageRep(cgImage: image)
                let name = expanded ? "expanded" : "collapsed"
                try! bitmap.representation(using: .png, properties: [:])!.write(to: URL(fileURLWithPath: ".build/verification/notch-\(name).png"))
            }
        }
        let awake = ImageRenderer(content: CatView(eyeOpen: 1, gaze: 0.025).frame(width: 120, height: 100).padding(20).background(.black))
        awake.scale = 2
        if let image = awake.cgImage {
            let bitmap = NSBitmapImageRep(cgImage: image)
            try! bitmap.representation(using: .png, properties: [:])!.write(to: URL(fileURLWithPath: ".build/verification/notch-awake-cat.png"))
        }
        for name in ["invitation", "preparing", "looking", "blinking", "finished", "closed-eyes", "closed-eyes-finished"] {
            let playback = NotchPlayback()
            playback.expanded = true; playback.contentVisible = true; playback.restMode = true
            if name == "preparing" { playback.session.prepare(now: Date(timeIntervalSince1970: 0)) }
            else if name != "invitation" { playback.session.start(blinking: name == "blinking", activity: name.hasPrefix("closed-eyes") ? .closedEyes : .lookingAway, now: Date(timeIntervalSince1970: 0)) }
            if name == "finished" || name == "closed-eyes-finished" { _ = playback.session.tick(now: Date(timeIntervalSince1970: 20)) }
            let renderer = ImageRenderer(content: NotchExperimentView(playback: playback, metrics: metrics, shaded: false).background(Color(white: 0.9)))
            renderer.scale = 2
            if let image = renderer.cgImage {
                try! NSBitmapImageRep(cgImage: image).representation(using: .png, properties: [:])!.write(to: URL(fileURLWithPath: ".build/verification/rest-\(name).png"))
            }
        }
        exit(0)
    }
    #endif
    let delegate = AppDelegate()
    app.delegate = delegate
    app.run()
}

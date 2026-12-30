import AppKit
import Combine

enum PauseDuration: CaseIterable, Equatable {
    case minutes30
    case hour1
    case indefinite

    var title: String {
        switch self {
        case .minutes30: return "暂停 30 分钟"
        case .hour1: return "暂停 1 小时"
        case .indefinite: return "直到手动恢复"
        }
    }

    var systemImage: String {
        switch self {
        case .minutes30: return "clock"
        case .hour1: return "clock.badge.checkmark"
        case .indefinite: return "pause.circle"
        }
    }

    var seconds: Int? {
        switch self {
        case .minutes30: return 30 * 60
        case .hour1: return 60 * 60
        case .indefinite: return nil
        }
    }
}

@MainActor final class ReminderModel: ObservableObject {
    @Published var mascot: MascotKind = MascotKind(rawValue: UserDefaults.standard.string(forKey: "mascotKind") ?? "") ?? (Bundle.main.bundleIdentifier == "local.rest-eye.beta" ? .golden : .cat) {
        didSet { UserDefaults.standard.set(mascot.rawValue, forKey: "mascotKind") }
    }
    let dogInk: DogInk = .color
    @Published var interval: Int {
        didSet { UserDefaults.standard.set(interval, forKey: "interval"); restart() }
    }
    let shaded = false
    @Published var paused = false
    @Published private(set) var pauseRemaining: Int?
    private var pauseDeadline: CountdownDeadline?
    private var pauseStarted: CountdownDeadline?
    @Published private(set) var screenPolicy = ScreenAvailabilityPolicy()
    private var screenMonitor: ScreenAvailabilityMonitor?
    var onScreenUnavailable: (() -> Void)?
    @Published private(set) var fullscreenPolicy = FullscreenReminderPolicy()
    @Published private(set) var idlePolicy = IdleActivityPolicy(
        isEnabled: UserDefaults.standard.object(forKey: "idleDetectionEnabled") as? Bool ?? true
    )
    var idleSecondsProvider: () -> TimeInterval? = { SystemIdleTime.secondsSinceLastInput() }
    var onIdleTransition: ((IdleTransition) -> Void)?
    @Published var idleDetectionEnabled = UserDefaults.standard.object(forKey: "idleDetectionEnabled") as? Bool ?? true {
        didSet {
            UserDefaults.standard.set(idleDetectionEnabled, forKey: "idleDetectionEnabled")
            let transition = idlePolicy.setEnabled(idleDetectionEnabled)
            if transition == .returnedActive {
                restartAllReminders()
            }
            if transition != .unchanged {
                onIdleTransition?(transition)
            }
        }
    }
    @Published var fullScreenRemindersEnabled = UserDefaults.standard.object(forKey: "fullScreenRemindersEnabled") as? Bool ?? true {
        didSet {
            UserDefaults.standard.set(fullScreenRemindersEnabled, forKey: "fullScreenRemindersEnabled")
            let wasSuppressed = fullscreenPolicy.suppressesAutomaticReminders
            fullscreenPolicy.allowsReminders = fullScreenRemindersEnabled
            applyFullscreenTransition(wasSuppressed: wasSuppressed)
        }
    }
    var fullscreenApplicationProvider = FullscreenDetector.fullscreenApplicationPID
    var onFullscreenSuppression: (() -> Void)?
    @Published var showMenuBarIcon = UserDefaults.standard.object(forKey: "showMenuBarIcon") as? Bool ?? true {
        didSet {
            UserDefaults.standard.set(showMenuBarIcon, forKey: "showMenuBarIcon")
            if !showMenuBarIcon {
                if placement != .notch { placement = .notch }
                if !hoverEnabled { hoverEnabled = true }
            }
        }
    }
    @Published var placement = ReminderPlacement(rawValue: UserDefaults.standard.string(forKey: "reminderPlacement") ?? "") ?? .notch {
        didSet {
            if !showMenuBarIcon && placement != .notch {
                placement = .notch
                return
            }
            UserDefaults.standard.set(placement.rawValue, forKey: "reminderPlacement")
        }
    }
    @Published var autoSwitchOnExternalDisplay = UserDefaults.standard.object(forKey: "autoSwitchOnExternalDisplay") as? Bool ?? true {
        didSet {
            UserDefaults.standard.set(autoSwitchOnExternalDisplay, forKey: "autoSwitchOnExternalDisplay")
        }
    }
    @Published var restEnabled = UserDefaults.standard.object(forKey: "restEnabled") as? Bool ?? true {
        didSet {
            UserDefaults.standard.set(restEnabled, forKey: "restEnabled")
            if restEnabled { restart() }
        }
    }
    @Published var closedEyesEnabled = UserDefaults.standard.object(forKey: "closedEyesEnabled") as? Bool ?? false {
        didSet {
            UserDefaults.standard.set(closedEyesEnabled, forKey: "closedEyesEnabled")
            if closedEyesEnabled { restartClosedEyes() }
        }
    }
    @Published var closedEyesInterval: Int {
        didSet { UserDefaults.standard.set(closedEyesInterval, forKey: "closedEyesInterval"); restartClosedEyes() }
    }
    @Published var closedEyesDuration: Int {
        didSet { UserDefaults.standard.set(closedEyesDuration, forKey: "closedEyesDuration") }
    }
    @Published var closedEyesRemaining = 1800
    private var closedEyesDeadline: CountdownDeadline
    var onClosedEyesDue: (() -> Bool)?
    @Published var blinkEnabled = UserDefaults.standard.object(forKey: "blinkEnabled") as? Bool ?? true {
        didSet { UserDefaults.standard.set(blinkEnabled, forKey: "blinkEnabled"); restartBlink() }
    }
    @Published var waterEnabled = UserDefaults.standard.object(forKey: "waterEnabled") as? Bool ?? false {
        didSet {
            UserDefaults.standard.set(waterEnabled, forKey: "waterEnabled")
            if waterEnabled { restartWater() }
        }
    }
    @Published var waterInterval: Int {
        didSet { UserDefaults.standard.set(waterInterval, forKey: "waterInterval"); restartWater() }
    }
    @Published var waterRemaining = 2700
    private var waterDeadline: CountdownDeadline
    var onWaterDue: (() -> Bool)?
    @Published var standUpEnabled = UserDefaults.standard.object(forKey: "standUpEnabled") as? Bool ?? false {
        didSet {
            UserDefaults.standard.set(standUpEnabled, forKey: "standUpEnabled")
            if standUpEnabled { restartStandUp() }
        }
    }
    @Published var standUpMinutes: Int {
        didSet { UserDefaults.standard.set(standUpMinutes, forKey: "standUpMinutes"); restartStandUp() }
    }
    @Published private(set) var continuousActiveSeconds = 0
    @Published var standUpRemaining = 3600
    private var activeSince = CountdownDeadline(seconds: 0)
    private var standUpRetry: CountdownDeadline?
    var onStandUpDue: (() -> Bool)?
    var hasEnabledScheduledReminder: Bool {
        restEnabled || closedEyesEnabled || blinkEnabled || waterEnabled || standUpEnabled
    }
    @Published var blinkInterval: Int {
        didSet { UserDefaults.standard.set(blinkInterval, forKey: "blinkInterval"); restartBlink() }
    }
    @Published var blinkRemaining = 300
    private var blinkClock = BlinkReminderClock()
    var onBlinkDue: (() -> Bool)?
    @Published var restDuration: Int {
        didSet { UserDefaults.standard.set(restDuration, forKey: "restDuration") }
    }
    @Published var longBreakMinutes: Int {
        didSet { UserDefaults.standard.set(longBreakMinutes, forKey: "longBreakMinutes") }
    }
    @Published var restActivity = EyeRestChoice(rawValue: UserDefaults.standard.string(forKey: "restActivity") ?? "") ?? .lookingAway {
        didSet { UserDefaults.standard.set(restActivity.rawValue, forKey: "restActivity") }
    }
    @Published var hoverEnabled = UserDefaults.standard.object(forKey: "hoverEnabled") as? Bool ?? true {
        didSet { UserDefaults.standard.set(hoverEnabled, forKey: "hoverEnabled") }
    }
    @Published var showNotchShortcuts = UserDefaults.standard.bool(forKey: "showNotchShortcuts") {
        didSet { UserDefaults.standard.set(showNotchShortcuts, forKey: "showNotchShortcuts") }
    }
    @Published var hapticOnRestComplete = UserDefaults.standard.object(forKey: "hapticOnRestComplete") as? Bool ?? true {
        didSet { UserDefaults.standard.set(hapticOnRestComplete, forKey: "hapticOnRestComplete") }
    }
    @Published var animationStyle = 0 {
        didSet { UserDefaults.standard.set(animationStyle, forKey: "animationStyle") }
    }
    @Published var remaining = 0
    private var deadline: CountdownDeadline
    private var timer: Timer?
    var onDue: (() -> Bool)?

    init(monitorScreen: Bool = true) {
        let saved = UserDefaults.standard.integer(forKey: "interval")
        let validIntervals = Array(stride(from: 10, through: 60, by: 5))
        let initialInterval = validIntervals.contains(saved) ? saved : 20
        interval = initialInterval
        let savedDuration = UserDefaults.standard.integer(forKey: "restDuration")
        restDuration = [20, 30, 60].contains(savedDuration) ? savedDuration : 20
        let savedLongBreak = UserDefaults.standard.integer(forKey: "longBreakMinutes")
        longBreakMinutes = [3, 5, 10].contains(savedLongBreak) ? savedLongBreak : 5
        let savedClosedEyesInterval = UserDefaults.standard.integer(forKey: "closedEyesInterval")
        let validClosedIntervals = Array(stride(from: 15, through: 60, by: 5))
        let initialClosedInterval = validClosedIntervals.contains(savedClosedEyesInterval) ? savedClosedEyesInterval : 30
        closedEyesInterval = initialClosedInterval
        let savedClosedEyesDuration = UserDefaults.standard.integer(forKey: "closedEyesDuration")
        closedEyesDuration = [10, 20, 30].contains(savedClosedEyesDuration) ? savedClosedEyesDuration : 10
        let savedBlink = UserDefaults.standard.integer(forKey: "blinkInterval")
        blinkInterval = [3, 5, 10].contains(savedBlink) ? savedBlink : 5
        let savedWater = UserDefaults.standard.integer(forKey: "waterInterval")
        let initialWater = [30, 45, 60, 90].contains(savedWater) ? savedWater : 45
        waterInterval = initialWater
        let savedStandUp = UserDefaults.standard.integer(forKey: "standUpMinutes")
        let initialStandUp = [45, 60, 90].contains(savedStandUp) ? savedStandUp : 60
        standUpMinutes = initialStandUp
        animationStyle = min(2, max(0, UserDefaults.standard.integer(forKey: "animationStyle")))
        deadline = CountdownDeadline(seconds: Double(initialInterval * 60))
        remaining = initialInterval * 60
        closedEyesDeadline = CountdownDeadline(seconds: Double(initialClosedInterval * 60))
        closedEyesRemaining = initialClosedInterval * 60
        waterDeadline = CountdownDeadline(seconds: Double(initialWater * 60))
        waterRemaining = initialWater * 60
        standUpRemaining = initialStandUp * 60
        restartBlink()
        if !showMenuBarIcon {
            placement = .notch
            hoverEnabled = true
        }
        fullscreenPolicy.allowsReminders = fullScreenRemindersEnabled
        timer = Timer.scheduledTimer(withTimeInterval: 1, repeats: true) { [weak self] _ in
            MainActor.assumeIsolated { self?.tick() }
        }
        if monitorScreen {
            screenMonitor = ScreenAvailabilityMonitor { [weak self] state in self?.updateScreenAvailability(state) }
        }
    }

    deinit { timer?.invalidate() }

    func stop() {
        timer?.invalidate()
        timer = nil
        screenMonitor = nil
    }

    func updateScreenAvailability(_ state: ScreenAvailabilityState) {
        guard state != screenPolicy.state else { return }
        switch screenPolicy.update(state) {
        case .suspended: onScreenUnavailable?()
        case .resumed:
            // This is a new work period, not time owed from before the break.
            // Keep the independent manual pause flag untouched.
            restartAllReminders()
        case .unchanged: break
        }
    }
    func tick() { tick(at: nil) }
    func tick(now: Date) { tick(at: now) }

    private func tick(at now: Date?) {
        screenMonitor?.refresh()
        if paused, let pauseDeadline {
            let left = max(0, Int(ceil(pauseDeadline.secondsLeft(now: now))))
            if left == 0 { resume(at: now) }
            else { pauseRemaining = left }
        }
        guard !screenPolicy.unavailable else { return }
        refreshFullscreen()
        guard !paused, !fullscreenPolicy.suppressesAutomaticReminders, hasEnabledScheduledReminder else { return }

        let idleTransition = idlePolicy.update(idleSeconds: idleSecondsProvider())
        if idleTransition != .unchanged {
            onIdleTransition?(idleTransition)
        }
        if idlePolicy.isIdle { return }
        if idleTransition == .returnedActive { restartAllReminders(at: now) }

        // Use one snapshot before deciding which reminders are ready or about to collide.
        let uptime = ProcessInfo.processInfo.systemUptime
        func secondsLeft(_ timer: CountdownDeadline) -> Int {
            max(0, Int(ceil(timer.secondsLeft(now: now, uptime: uptime))))
        }
        if restEnabled { remaining = secondsLeft(deadline) }
        if closedEyesEnabled { closedEyesRemaining = secondsLeft(closedEyesDeadline) }
        if blinkEnabled { blinkRemaining = blinkClock.remaining(at: now, uptime: uptime) }
        if waterEnabled { waterRemaining = secondsLeft(waterDeadline) }
        continuousActiveSeconds = max(0, Int(-activeSince.secondsLeft(now: now, uptime: uptime)))
        if standUpEnabled {
            standUpRemaining = max(0, standUpMinutes * 60 - continuousActiveSeconds, standUpRetry.map(secondsLeft) ?? 0)
        }

        let retrySeconds = 60
        var presented = false
        func shouldRetry(remaining: Int, show: (() -> Bool)?, restart: () -> Void) -> Bool {
            if presented { return remaining < retrySeconds }
            guard remaining == 0 else { return false }
            guard show?() == true else { return true }
            restart()
            presented = true
            return false
        }

        if standUpEnabled, shouldRetry(remaining: standUpRemaining, show: onStandUpDue, restart: { restartStandUp(at: now) }) {
            standUpRemaining = retrySeconds
            standUpRetry = CountdownDeadline(seconds: Double(retrySeconds), now: now)
        }
        if restEnabled, shouldRetry(remaining: remaining, show: onDue, restart: { restart(at: now) }) {
            resetRestCountdown(seconds: retrySeconds, at: now)
        }
        if closedEyesEnabled, shouldRetry(remaining: closedEyesRemaining, show: onClosedEyesDue, restart: { restartClosedEyes(at: now) }) {
            resetClosedEyesCountdown(seconds: retrySeconds, at: now)
        }
        if blinkEnabled, shouldRetry(remaining: blinkRemaining, show: onBlinkDue, restart: { restartBlink(at: now) }) {
            blinkRemaining = retrySeconds
            blinkClock.postpone(seconds: retrySeconds, at: now)
        }
        if waterEnabled, shouldRetry(remaining: waterRemaining, show: onWaterDue, restart: { restartWater(at: now) }) {
            resetWaterCountdown(seconds: retrySeconds, at: now)
        }
    }
    func refreshFullscreen() {
        // Keep the underlying full-screen state while our quick menu/settings is active.
        guard NSWorkspace.shared.frontmostApplication?.processIdentifier != ProcessInfo.processInfo.processIdentifier else { return }
        let applicationPID = fullscreenApplicationProvider()
        guard applicationPID != fullscreenPolicy.applicationPID else { return }
        let wasSuppressed = fullscreenPolicy.suppressesAutomaticReminders
        fullscreenPolicy.update(applicationPID: applicationPID)
        applyFullscreenTransition(wasSuppressed: wasSuppressed)
        if CommandLine.arguments.contains("--trace-fullscreen") {
            print("Fullscreen detected: \(fullscreenPolicy.isFullscreen); auto reminders suppressed: \(fullscreenPolicy.suppressesAutomaticReminders)")
            fflush(stdout)
        }
    }
    func toggleFullscreenPause() {
        let wasSuppressed = fullscreenPolicy.suppressesAutomaticReminders
        fullscreenPolicy.toggleTemporaryPause()
        applyFullscreenTransition(wasSuppressed: wasSuppressed)
    }
    private func applyFullscreenTransition(wasSuppressed: Bool) {
        let suppressed = fullscreenPolicy.suppressesAutomaticReminders
        guard wasSuppressed != suppressed else { return }
        restartAllReminders()
        if suppressed { onFullscreenSuppression?() }
    }
    var statusText: String {
        if !hasEnabledScheduledReminder { return "定时提醒已全部关闭" }
        if paused {
            if let pauseRemaining {
                return "已暂停 · \(Self.formatCountdown(pauseRemaining)) 后恢复"
            }
            return "提醒已暂停"
        }
        if screenPolicy.unavailable { return "屏幕休息期间已暂停提醒" }
        if fullscreenPolicy.suppressesAutomaticReminders { return "全屏期间已暂停提醒" }
        if idlePolicy.isIdle { return "暂离空闲，回来后重新计时" }
        var upcoming: [(String, Int)] = []
        if restEnabled { upcoming.append(("看远处", remaining)) }
        if closedEyesEnabled { upcoming.append(("闭眼", closedEyesRemaining)) }
        if blinkEnabled { upcoming.append(("眨眼", blinkRemaining)) }
        if waterEnabled { upcoming.append(("喝水", waterRemaining)) }
        if standUpEnabled { upcoming.append(("站起来", standUpRemaining)) }
        if let next = upcoming.min(by: { $0.1 < $1.1 }) {
            return "下次\(next.0)还有 \(Self.formatCountdown(next.1))"
        }
        return "定时提醒已全部关闭"
    }
    var resumeActionTitle: String {
        if let pauseRemaining {
            return "继续提醒 · 剩 \(Self.formatCountdown(pauseRemaining))"
        }
        return "继续提醒 · 已暂停"
    }
    func restartBlink() { restartBlink(at: nil) }

    private func restartBlink(at now: Date?) {
        blinkRemaining = blinkInterval * 60
        blinkClock.postpone(seconds: blinkRemaining, at: now)
    }
    func restartClosedEyes() { restartClosedEyes(at: nil) }

    private func restartClosedEyes(at now: Date?) {
        resetClosedEyesCountdown(seconds: closedEyesInterval * 60, at: now)
    }

    private func resetClosedEyesCountdown(seconds: Int, at now: Date? = nil) {
        closedEyesRemaining = seconds
        closedEyesDeadline = CountdownDeadline(seconds: Double(seconds), now: now)
    }
    func restartWater() { restartWater(at: nil) }

    private func restartWater(at now: Date?) {
        resetWaterCountdown(seconds: waterInterval * 60, at: now)
    }

    private func resetWaterCountdown(seconds: Int, at now: Date? = nil) {
        waterRemaining = seconds
        waterDeadline = CountdownDeadline(seconds: Double(seconds), now: now)
    }

    func restartStandUp() { restartStandUp(at: nil) }

    private func restartStandUp(at now: Date?) {
        activeSince = CountdownDeadline(seconds: 0, now: now)
        standUpRetry = nil
        if paused { pauseStarted = activeSince }
        continuousActiveSeconds = 0
        standUpRemaining = standUpMinutes * 60
    }

    func restartAllReminders() { restartAllReminders(at: nil) }

    func restartAllReminders(at now: Date?) {
        restart(at: now)
        restartClosedEyes(at: now)
        restartBlink(at: now)
        restartWater(at: now)
        restartStandUp(at: now)
    }

    func restCompleted(_ activity: EyeRestActivity, source: RestTriggerSource, at now: Date? = nil) {
        switch activity {
        case .lookingAway: restart(at: now)
        case .closedEyes: restartClosedEyes(at: now)
        case .combined:
            restart(at: now)
            restartClosedEyes(at: now)
        case .longBreak:
            if source == .automatic { restartStandUp(at: now) }
        }
    }

    func restart() { restart(at: nil) }

    private func restart(at now: Date?) {
        resetRestCountdown(seconds: interval * 60, at: now)
    }

    private func resetRestCountdown(seconds: Int, at now: Date? = nil) {
        remaining = seconds
        deadline = CountdownDeadline(seconds: Double(seconds), now: now)
    }
    func snooze() {
        resume()
        restartBlink()
        if restEnabled { resetRestCountdown(seconds: 5 * 60) }
        if closedEyesEnabled { resetClosedEyesCountdown(seconds: 5 * 60) }
    }
    func pause(for duration: PauseDuration, at now: Date? = nil) {
        if !paused { pauseStarted = CountdownDeadline(seconds: 0, now: now) }
        paused = true
        if let seconds = duration.seconds {
            pauseRemaining = seconds
            pauseDeadline = CountdownDeadline(seconds: Double(seconds), now: now)
        } else {
            pauseRemaining = nil
            pauseDeadline = nil
        }
    }
    func resume(at now: Date? = nil) {
        guard paused else { return }
        paused = false
        pauseRemaining = nil
        pauseDeadline = nil
        resetRestCountdown(seconds: remaining, at: now)
        resetClosedEyesCountdown(seconds: closedEyesRemaining, at: now)
        blinkClock.postpone(seconds: blinkRemaining, at: now)
        resetWaterCountdown(seconds: waterRemaining, at: now)
        if let pauseStarted {
            let elapsed = max(0, -pauseStarted.secondsLeft(now: now))
            activeSince = activeSince.advanced(by: elapsed)
            standUpRetry = standUpRetry?.advanced(by: elapsed)
        }
        pauseStarted = nil
    }
    func togglePause() {
        if paused {
            resume()
        } else {
            pause(for: .indefinite)
        }
    }
    var countdown: String { Self.formatCountdown(remaining) }

    static func formatCountdown(_ seconds: Int) -> String {
        let clamped = max(0, seconds)
        let hours = clamped / 3600
        let minutes = (clamped % 3600) / 60
        let secs = clamped % 60
        if hours > 0 {
            return String(format: "%d:%02d:%02d", hours, minutes, secs)
        }
        return String(format: "%02d:%02d", minutes, secs)
    }
}

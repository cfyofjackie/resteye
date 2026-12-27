import AppKit
import SwiftUI

enum SettingsSurfaceTheme: String, CaseIterable, Identifiable {
    case monochrome, liquidGlass
    var id: String { rawValue }
    var title: String {
        switch self {
        case .monochrome: return "纯黑白"
        case .liquidGlass: return "液态玻璃"
        }
    }
}

enum PickerInteractionStyle: String, CaseIterable, Identifiable {
    case rulerWheel, nativeMenu
    var id: String { rawValue }
    var title: String {
        switch self {
        case .rulerWheel: return "刻度滚轮"
        case .nativeMenu: return "原生下拉"
        }
    }
}

@MainActor final class SettingsUIThemeStore: ObservableObject {
    @Published var theme: SettingsSurfaceTheme {
        didSet { UserDefaults.standard.set(theme.rawValue, forKey: "settingsSurfaceTheme") }
    }
    @Published var pickerStyle: PickerInteractionStyle {
        didSet { UserDefaults.standard.set(pickerStyle.rawValue, forKey: "settingsPickerInteractionStyle") }
    }

    init() {
        let savedTheme = UserDefaults.standard.string(forKey: "settingsSurfaceTheme") ?? ""
        theme = SettingsSurfaceTheme(rawValue: savedTheme) ?? .monochrome
        let savedPicker = UserDefaults.standard.string(forKey: "settingsPickerInteractionStyle") ?? ""
        pickerStyle = PickerInteractionStyle(rawValue: savedPicker) ?? .rulerWheel
    }
}

private enum SettingsTab: String, CaseIterable, Identifiable {
    case reminders, mascot, display
    var id: String { rawValue }
    var title: String {
        switch self {
        case .reminders: return "提醒与休息"
        case .mascot: return "陪伴角色"
        case .display: return "显示与场景"
        }
    }
    var systemImage: String {
        switch self {
        case .reminders: return "clock"
        case .mascot: return "pawprint"
        case .display: return "slider.horizontal.3"
        }
    }
}

struct RestSettingsView: View {
    @ObservedObject var model: ReminderModel
    @ObservedObject var themeStore: SettingsUIThemeStore
    @ObservedObject var updater: AppUpdater
    var previewLongBreak: () -> Void

    @Environment(\.colorScheme) private var colorScheme
    @State private var selectedTab: SettingsTab = .reminders

    private var isGlass: Bool { themeStore.theme == .liquidGlass }
    private var isWheel: Bool { themeStore.pickerStyle != .nativeMenu }
    private var isIsolatedTest: Bool { CommandLine.arguments.contains("--isolated-test") }

    private var restActivityDescription: String {
        switch model.restActivity {
        case .random:
            return "每次提醒随机选一种：看远处或闭眼小憩，也可能连续选到同一种。"
        case .combined:
            return "先望远 20 秒，再自动闭眼小憩 10 秒，中途不用点击。"
        case .closedEyes:
            return "每次提醒都轻轻闭眼小憩 10 秒，不用用力。"
        case .lookingAway:
            return "每次提醒都看远处，时长可在下方调整。"
        }
    }

    private var awayDurationDisabled: Bool {
        model.restActivity == .closedEyes || model.restActivity == .combined
    }

    private var intervalOptions: [WheelOption<Int>] {
        let majorStops: Set<Int> = [10, 20, 30, 45, 60]
        return stride(from: 10, through: 60, by: 5).map { minutes in
            WheelOption(
                value: minutes,
                buttonTitle: "\(minutes) min",
                displayValue: "\(minutes)",
                unit: "min",
                isMajor: majorStops.contains(minutes)
            )
        }
    }

    private var restActivityOptions: [WheelOption<EyeRestChoice>] {
        [
            WheelOption(value: .lookingAway, buttonTitle: "看远处", displayValue: "看远处", unit: nil, isMajor: true),
            WheelOption(value: .closedEyes, buttonTitle: "闭眼小憩", displayValue: "闭眼小憩", unit: nil, isMajor: true),
            WheelOption(value: .combined, buttonTitle: "组合休息", displayValue: "组合休息", unit: nil, isMajor: true),
            WheelOption(value: .random, buttonTitle: "随机", displayValue: "随机", unit: nil, isMajor: true)
        ]
    }

    private var restDurationOptions: [WheelOption<Int>] {
        [
            WheelOption(value: 20, buttonTitle: "20 sec", displayValue: "20", unit: "sec", isMajor: true),
            WheelOption(value: 30, buttonTitle: "30 sec", displayValue: "30", unit: "sec", isMajor: false),
            WheelOption(value: 60, buttonTitle: "1 min", displayValue: "1", unit: "min", isMajor: true)
        ]
    }

    private var closedEyesIntervalOptions: [WheelOption<Int>] {
        let majorStops: Set<Int> = [15, 30, 45, 60]
        return stride(from: 15, through: 60, by: 5).map { minutes in
            WheelOption(
                value: minutes,
                buttonTitle: "\(minutes) min",
                displayValue: "\(minutes)",
                unit: "min",
                isMajor: majorStops.contains(minutes)
            )
        }
    }

    private var closedEyesDurationOptions: [WheelOption<Int>] {
        [
            WheelOption(value: 10, buttonTitle: "10 sec", displayValue: "10", unit: "sec", isMajor: true),
            WheelOption(value: 20, buttonTitle: "20 sec", displayValue: "20", unit: "sec", isMajor: false),
            WheelOption(value: 30, buttonTitle: "30 sec", displayValue: "30", unit: "sec", isMajor: true)
        ]
    }

    private var blinkIntervalOptions: [WheelOption<Int>] {
        [
            WheelOption(value: 3, buttonTitle: "3 min", displayValue: "3", unit: "min", isMajor: true),
            WheelOption(value: 5, buttonTitle: "5 min", displayValue: "5", unit: "min", isMajor: false),
            WheelOption(value: 10, buttonTitle: "10 min", displayValue: "10", unit: "min", isMajor: true)
        ]
    }

    private var waterIntervalOptions: [WheelOption<Int>] {
        [
            WheelOption(value: 30, buttonTitle: "30 min", displayValue: "30", unit: "min", isMajor: true),
            WheelOption(value: 45, buttonTitle: "45 min", displayValue: "45", unit: "min", isMajor: false),
            WheelOption(value: 60, buttonTitle: "60 min", displayValue: "60", unit: "min", isMajor: true),
            WheelOption(value: 90, buttonTitle: "90 min", displayValue: "90", unit: "min", isMajor: true)
        ]
    }

    private var standUpMinutesOptions: [WheelOption<Int>] {
        [
            WheelOption(value: 45, buttonTitle: "45 min", displayValue: "45", unit: "min", isMajor: true),
            WheelOption(value: 60, buttonTitle: "60 min", displayValue: "60", unit: "min", isMajor: true),
            WheelOption(value: 90, buttonTitle: "90 min", displayValue: "90", unit: "min", isMajor: true)
        ]
    }

    private var longBreakOptions: [WheelOption<Int>] {
        [
            WheelOption(value: 3, buttonTitle: "3 min", displayValue: "3", unit: "min", isMajor: true),
            WheelOption(value: 5, buttonTitle: "5 min", displayValue: "5", unit: "min", isMajor: false),
            WheelOption(value: 10, buttonTitle: "10 min", displayValue: "10", unit: "min", isMajor: true)
        ]
    }

    private var animationStyleOptions: [WheelOption<Int>] {
        [
            WheelOption(value: 0, buttonTitle: "眯眼", displayValue: "眯眼", unit: nil, isMajor: true),
            WheelOption(value: 1, buttonTitle: "轻跳", displayValue: "轻跳", unit: nil, isMajor: true),
            WheelOption(value: 2, buttonTitle: "左右晃", displayValue: "左右晃", unit: nil, isMajor: true)
        ]
    }

    var body: some View {
        ZStack {
            windowBackdrop
                .ignoresSafeArea()

            VStack(alignment: .leading, spacing: 0) {
                headerBar
                    .padding(.horizontal, 22)
                    .padding(.top, 34)
                    .padding(.bottom, 12)

                if updater.state.hasActionableUpdate {
                    updateBanner
                        .padding(.horizontal, 22)
                        .padding(.bottom, 10)
                }

                tabBar
                    .padding(.horizontal, 22)
                    .padding(.bottom, 12)

                ScrollView(.vertical, showsIndicators: true) {
                    VStack(alignment: .leading, spacing: 14) {
                        switch selectedTab {
                        case .reminders:
                            remindersSections
                        case .mascot:
                            mascotSections
                        case .display:
                            displaySections
                        }
                    }
                    .padding(.horizontal, 22)
                    .padding(.top, 2)
                    .padding(.bottom, 18)
                }

                Rectangle()
                    .fill(dividerColor)
                    .frame(height: 1)

                HStack {
                    Text("设置会自动保存")
                        .font(.caption)
                        .foregroundStyle(.secondary)
                    Spacer()
                    if selectedTab == .reminders {
                        Text("点击右侧胶囊弹出竖向磁吸滚轮，支持上下滑动")
                            .font(.caption)
                            .foregroundStyle(.secondary)
                    }
                }
                .padding(.horizontal, 22)
                .padding(.vertical, 10)
                .background(footerBackground)
            }
        }
        .frame(width: 548, height: 655)
    }

    // MARK: - Surfaces

    @ViewBuilder
    private var windowBackdrop: some View {
        if isGlass {
            GlassWindowBackdropView()
        } else {
            colorScheme == .dark ? Color(white: 0.07) : Color(white: 0.965)
        }
    }

    private var dividerColor: Color {
        if isGlass {
            return colorScheme == .dark ? Color.white.opacity(0.12) : Color.black.opacity(0.08)
        }
        return colorScheme == .dark ? Color.white.opacity(0.10) : Color.black.opacity(0.08)
    }

    private var footerBackground: Color {
        if isGlass {
            return colorScheme == .dark ? Color.black.opacity(0.14) : Color.white.opacity(0.22)
        }
        return colorScheme == .dark ? Color(white: 0.09) : Color(white: 0.985)
    }

    // MARK: - Header & Tabs

    private var headerBar: some View {
        HStack(alignment: .center, spacing: 14) {
            ChosenMascot(kind: model.mascot, ink: model.dogInk, shaded: model.shaded, eyeOpen: (model.mascot == .bichon || model.mascot.isDogPack || model.mascot == .golden) ? 1 : 0)
                .frame(width: 52, height: 42)
            SettingsStatusHeader(model: model, isIsolatedTest: isIsolatedTest, isGlass: isGlass)
            Spacer(minLength: 8)
        }
    }

    @ViewBuilder
    private var updateBanner: some View {
        let bannerFill: Color = isGlass
            ? (colorScheme == .dark ? Color.white.opacity(0.10) : Color.white.opacity(0.45))
            : (colorScheme == .dark ? Color.white.opacity(0.08) : Color.black.opacity(0.045))
        let bannerStroke: Color = colorScheme == .dark ? Color.white.opacity(0.14) : Color.black.opacity(0.09)

        HStack(spacing: 10) {
            Image(systemName: "sparkles")
                .font(.system(size: 13, weight: .semibold))
                .foregroundStyle(.primary)

            switch updater.state {
            case .available(let release):
                VStack(alignment: .leading, spacing: 1) {
                    Text("发现新版本 \(release.tagName)")
                        .font(.system(size: 12.5, weight: .semibold))
                    Text(updater.canInstallInPlace ? "下载完成后点击重启即可更新" : "可前往 GitHub 下载最新版")
                        .font(.system(size: 11))
                        .foregroundStyle(.secondary)
                }
                Spacer(minLength: 8)
                SettingsActionButton(updater.canInstallInPlace ? "下载更新" : "前往下载", isGlass: isGlass) {
                    updater.downloadUpdate()
                }
            case .downloading(let release, let progress):
                VStack(alignment: .leading, spacing: 4) {
                    Text("正在下载 \(release.tagName) · \(Int(progress * 100))%")
                        .font(.system(size: 12, weight: .medium))
                        .monospacedDigit()
                    ProgressView(value: progress)
                        .progressViewStyle(.linear)
                }
                Spacer(minLength: 4)
            case .readyToRestart(let release, _):
                VStack(alignment: .leading, spacing: 1) {
                    Text("\(release.tagName) 已准备就绪")
                        .font(.system(size: 12.5, weight: .semibold))
                    Text("重启应用即可自动完成更新")
                        .font(.system(size: 11))
                        .foregroundStyle(.secondary)
                }
                Spacer(minLength: 8)
                SettingsActionButton("重启以更新", isGlass: isGlass) {
                    updater.restartToUpdate()
                }
            default:
                EmptyView()
            }
        }
        .padding(.horizontal, 12)
        .padding(.vertical, 9)
        .background(
            RoundedRectangle(cornerRadius: 12, style: .continuous)
                .fill(bannerFill)
        )
        .overlay(
            RoundedRectangle(cornerRadius: 12, style: .continuous)
                .strokeBorder(bannerStroke, lineWidth: 0.75)
        )
    }

    @ViewBuilder
    private var tabBar: some View {
        if isGlass, #available(macOS 26.0, *) {
            // Apply .glassEffect directly to the active label (never inside .background) so text always renders cleanly on top.
            let trackFill = colorScheme == .dark ? Color.black.opacity(0.32) : Color.black.opacity(0.085)
            let trackStroke = colorScheme == .dark ? Color.white.opacity(0.12) : Color.black.opacity(0.07)
            let activeTint = colorScheme == .dark ? Color.white.opacity(0.16) : Color.white.opacity(0.55)

            HStack(spacing: 4) {
                ForEach(SettingsTab.allCases) { tab in
                    let active = selectedTab == tab
                    Button {
                        if selectedTab != tab {
                            selectedTab = tab
                            NSHapticFeedbackManager.defaultPerformer.perform(.alignment, performanceTime: .now)
                        }
                    } label: {
                        tabLabel(tab: tab, active: active)
                            .foregroundStyle(active ? .primary : .secondary)
                            .modifier(ActiveGlassCapsuleModifier(active: active, tint: activeTint, dark: colorScheme == .dark))
                    }
                    .buttonStyle(.plain)
                }
            }
            .padding(3.5)
            .background(
                Capsule(style: .continuous)
                    .fill(trackFill)
            )
            .overlay(
                Capsule(style: .continuous)
                    .strokeBorder(trackStroke, lineWidth: 0.75)
            )
        } else {
            HStack(spacing: 4) {
                ForEach(SettingsTab.allCases) { tab in
                    let active = selectedTab == tab
                    Button {
                        if selectedTab != tab {
                            selectedTab = tab
                            NSHapticFeedbackManager.defaultPerformer.perform(.alignment, performanceTime: .now)
                        }
                    } label: {
                        tabLabel(tab: tab, active: active)
                            .foregroundStyle(monochromeTabForeground(active: active))
                            .background(
                                RoundedRectangle(cornerRadius: 8, style: .continuous)
                                    .fill(monochromeTabFill(active: active))
                            )
                    }
                    .buttonStyle(.plain)
                }
            }
            .padding(3)
            .background(
                RoundedRectangle(cornerRadius: 10, style: .continuous)
                    .fill(colorScheme == .dark ? Color.white.opacity(0.08) : Color.black.opacity(0.06))
            )
        }
    }

    private func tabLabel(tab: SettingsTab, active: Bool) -> some View {
        HStack(spacing: 6) {
            Image(systemName: tab.systemImage)
                .font(.system(size: 12, weight: active ? .semibold : .medium))
            Text(tab.title)
                .font(.system(size: 13, weight: active ? .semibold : .regular))
        }
        .frame(maxWidth: .infinity)
        .padding(.vertical, 7.5)
        .contentShape(Capsule())
    }

    private func monochromeTabForeground(active: Bool) -> Color {
        if !active { return .secondary }
        return colorScheme == .dark ? Color(white: 0.08) : .white
    }

    private func monochromeTabFill(active: Bool) -> Color {
        if !active { return .clear }
        return colorScheme == .dark ? Color(white: 0.94) : Color(white: 0.12)
    }

    // MARK: - Tab 1: 提醒与休息

    @ViewBuilder
    private var remindersSections: some View {
        Text("短休息")
            .font(.system(size: 12, weight: .semibold))
            .foregroundStyle(.secondary)
            .padding(.leading, 6)

        CollapsibleReminderCard("看远处", isOn: $model.restEnabled, subtitle: "独立计时，抬眼看看窗外或远处。", isGlass: isGlass) {
            SettingsRow("间隔") {
                UnifiedOptionPicker(
                    options: intervalOptions,
                    selection: $model.interval,
                    interactionStyle: .rulerWheel,
                    isGlass: isGlass,
                    wheelWidth: 112
                )
            }

            SettingsCardDivider(isGlass: isGlass)

            SettingsRow("持续时长", subtitle: "开始后移开鼠标也会继续计时，修改从下一次生效。") {
                UnifiedOptionPicker(
                    options: restDurationOptions,
                    selection: $model.restDuration,
                    interactionStyle: .rulerWheel,
                    isGlass: isGlass,
                    wheelWidth: 112
                )
            }
        }

        CollapsibleReminderCard("闭眼小憩", isOn: $model.closedEyesEnabled, subtitle: "独立计时，轻轻闭眼放松一下。", isGlass: isGlass) {
            SettingsRow("间隔") {
                UnifiedOptionPicker(
                    options: closedEyesIntervalOptions,
                    selection: $model.closedEyesInterval,
                    interactionStyle: .rulerWheel,
                    isGlass: isGlass,
                    wheelWidth: 112
                )
            }

            SettingsCardDivider(isGlass: isGlass)

            SettingsRow("持续时长") {
                UnifiedOptionPicker(
                    options: closedEyesDurationOptions,
                    selection: $model.closedEyesDuration,
                    interactionStyle: .rulerWheel,
                    isGlass: isGlass,
                    wheelWidth: 112
                )
            }
        }

        Text("轻提示")
            .font(.system(size: 12, weight: .semibold))
            .foregroundStyle(.secondary)
            .padding(.leading, 6)
            .padding(.top, 4)

        CollapsibleReminderCard("眨眼提醒", isOn: $model.blinkEnabled, subtitle: "探头轻提示，自动收起。", isGlass: isGlass) {
            SettingsRow("间隔") {
                UnifiedOptionPicker(
                    options: blinkIntervalOptions,
                    selection: $model.blinkInterval,
                    interactionStyle: .rulerWheel,
                    isGlass: isGlass,
                    wheelWidth: 112
                )
            }
        }

        CollapsibleReminderCard("喝口水", isOn: $model.waterEnabled, subtitle: "探头轻提示，自动收起，大休息后自动避让。", isGlass: isGlass) {
            SettingsRow("间隔") {
                UnifiedOptionPicker(
                    options: waterIntervalOptions,
                    selection: $model.waterInterval,
                    interactionStyle: .rulerWheel,
                    isGlass: isGlass,
                    wheelWidth: 112
                )
            }
        }

        Text("久坐活动")
            .font(.system(size: 12, weight: .semibold))
            .foregroundStyle(.secondary)
            .padding(.leading, 6)
            .padding(.top, 4)

        CollapsibleReminderCard("站起来转转", isOn: $model.standUpEnabled, subtitle: "按连续活跃时长触发（离开 5 分钟自动清零），触发后重置短休息与轻提示。", isGlass: isGlass) {
            SettingsRow("连续活跃多久提醒") {
                UnifiedOptionPicker(
                    options: standUpMinutesOptions,
                    selection: $model.standUpMinutes,
                    interactionStyle: .rulerWheel,
                    isGlass: isGlass,
                    wheelWidth: 112
                )
            }
        }
    }

    // MARK: - Tab 2: 陪伴角色

    private var visibleMascots: [MascotKind] {
        MascotKind.allCases.filter { kind in
            kind != .bichon || kind == model.mascot
        }
    }

    @ViewBuilder
    private var mascotSections: some View {
        SettingsCardSection("全部（\(visibleMascots.count)）", isGlass: isGlass) {
            mascotGalleryGrid
                .padding(12)
        }
    }

    private var mascotGalleryGrid: some View {
        let columns = Array(repeating: GridItem(.flexible(), spacing: 8), count: 4)
        return LazyVGrid(columns: columns, spacing: 8) {
            ForEach(Array(visibleMascots.enumerated()), id: \.element.id) { index, kind in
                let row = index / 4
                let col = index % 4
                MascotGridCell(
                    kind: kind,
                    selected: model.mascot == kind,
                    dogInk: model.dogInk,
                    shaded: model.shaded,
                    isGlass: isGlass,
                    introDelay: 0.06 + Double(row + col) * 0.065
                ) {
                    if model.mascot != kind {
                        withAnimation(.easeOut(duration: 0.16)) {
                            model.mascot = kind
                        }
                        NSHapticFeedbackManager.defaultPerformer.perform(.alignment, performanceTime: .now)
                    }
                }
            }
        }
    }

    // MARK: - Tab 3: 显示与场景

    @ViewBuilder
    private var displaySections: some View {
        SettingsCardSection("显示与行为", isGlass: isGlass) {
            SettingsRow(
                "在菜单栏显示图标",
                subtitle: model.showMenuBarIcon
                    ? "点击菜单栏图标可查看倒计时、暂停或打开设置。"
                    : "已隐藏菜单栏图标，可右键刘海操作或再次打开应用唤出设置。"
            ) {
                SettingsToggle(isOn: $model.showMenuBarIcon, isGlass: isGlass)
            }
        }

        SettingsCardSection("提醒位置", isGlass: isGlass) {
            SettingsRow(
                "展开位置",
                subtitle: model.placement == .notch
                    ? "\(model.mascot.title)和提醒在刘海展开。"
                    : "\(model.mascot.title)和提醒在菜单栏图标下方展开。"
            ) {
                SettingsSegmentControl(
                    options: [
                        (ReminderPlacement.notch, "刘海"),
                        (ReminderPlacement.menuBar, "菜单栏")
                    ],
                    selection: $model.placement,
                    isGlass: isGlass
                )
                .disabled(!model.showMenuBarIcon)
            }
        }

        SettingsCardSection("悬停与快捷操作", isGlass: isGlass) {
            SettingsRow(
                "鼠标移入展开",
                subtitle: isIsolatedTest ? "测试版关闭自动悬停。" : "悬停刘海或菜单栏小家伙时展开面板。"
            ) {
                SettingsToggle(isOn: $model.hoverEnabled, isGlass: isGlass)
                    .disabled(isIsolatedTest || !model.showMenuBarIcon)
            }

            SettingsCardDivider(isGlass: isGlass)

            SettingsRow("刘海展开时显示快捷按钮", subtitle: "默认关闭，保持悬停界面极简。") {
                SettingsToggle(isOn: $model.showNotchShortcuts, isGlass: isGlass)
                    .disabled(model.placement != .notch)
            }
        }

        SettingsCardSection("菜单栏动作", isGlass: isGlass) {
            SettingsRow("菜单栏\(model.mascot.title)动作", subtitle: "图标的待机小动作。") {
                UnifiedOptionPicker(
                    options: animationStyleOptions,
                    selection: $model.animationStyle,
                    interactionStyle: .rulerWheel,
                    isGlass: isGlass,
                    wheelWidth: 112
                )
                .disabled(!model.showMenuBarIcon)
            }
        }

        SettingsCardSection("全屏使用", isGlass: isGlass) {
            SettingsRow(
                "全屏时也提醒",
                subtitle: "看视频时可在菜单里临时暂停本次全屏。"
            ) {
                SettingsToggle(isOn: $model.fullScreenRemindersEnabled, isGlass: isGlass)
            }

            if model.fullscreenPolicy.isFullscreen {
                SettingsCardDivider(isGlass: isGlass)
                HStack {
                    Spacer()
                    SettingsActionButton(
                        model.fullscreenPolicy.temporarilyPaused ? "恢复本次全屏提醒" : "本次全屏暂停提醒",
                        isGlass: isGlass
                    ) {
                        model.toggleFullscreenPause()
                    }
                    .disabled(!model.fullScreenRemindersEnabled)
                }
                .padding(.horizontal, 14)
                .padding(.vertical, 10)
            }
        }

        SettingsCardSection("震动提醒", isGlass: isGlass) {
            SettingsRow(
                "结束时震动提醒",
                subtitle: "看远处或闭眼小憩结束时轻震 3 下，手放触控板上可感知。"
            ) {
                HStack(spacing: 10) {
                    SettingsActionButton("试震", isGlass: isGlass) {
                        HapticFeedback.playRestCompletePulse()
                    }
                    SettingsToggle(isOn: $model.hapticOnRestComplete, isGlass: isGlass)
                }
            }
        }

        SettingsCardSection("智能空闲检测", isGlass: isGlass) {
            SettingsRow(
                "无操作时自动暂停",
                subtitle: "5 分钟无键鼠或触控板操作时自动暂停，回来后重新计时。"
            ) {
                SettingsToggle(isOn: $model.idleDetectionEnabled, isGlass: isGlass)
            }
        }

        SettingsCardSection("界面风格", isGlass: isGlass) {
            SettingsRow("主题外观") {
                SettingsSegmentControl(
                    options: SettingsSurfaceTheme.allCases.map { ($0, $0.title) },
                    selection: $themeStore.theme,
                    isGlass: isGlass
                )
            }
        }

        SettingsCardSection("软件更新", isGlass: isGlass) {
            SettingsRow("当前版本 v\(updater.currentVersionString)", subtitle: updateStatusSubtitle) {
                updateActionControl
            }
        }
    }

    private var updateStatusSubtitle: String {
        switch updater.state {
        case .idle:
            return "自动检查 GitHub Releases 新版本，有更新时小动物会从刘海提醒你。"
        case .checking:
            return "正在检查是否有新版本…"
        case .upToDate:
            return "当前已是最新版本。"
        case .available(let release):
            return updater.canInstallInPlace
                ? "发现新版本 \(release.tagName)，可后台下载后一键重启更新。"
                : "发现新版本 \(release.tagName)，请前往 GitHub 下载安装包。"
        case .downloading(let release, let progress):
            return "正在下载 \(release.tagName)（\(Int(progress * 100))%）…"
        case .readyToRestart(let release, _):
            return "\(release.tagName) 已下载完成，点击右侧按钮重启即可更新。"
        case .failed(let message):
            return message
        }
    }

    @ViewBuilder
    private var updateActionControl: some View {
        switch updater.state {
        case .checking:
            ProgressView()
                .controlSize(.small)
        case .available:
            SettingsActionButton(updater.canInstallInPlace ? "下载更新" : "前往下载", isGlass: isGlass) {
                updater.downloadUpdate()
            }
        case .downloading(_, let progress):
            Text("\(Int(progress * 100))%")
                .font(.system(size: 12, weight: .medium))
                .foregroundStyle(.secondary)
                .monospacedDigit()
        case .readyToRestart:
            SettingsActionButton("重启以更新", isGlass: isGlass) {
                updater.restartToUpdate()
            }
        case .failed:
            HStack(spacing: 8) {
                SettingsActionButton("重试", isGlass: isGlass) {
                    updater.checkForUpdates(userInitiated: true)
                }
                SettingsActionButton("下载页", isGlass: isGlass) {
                    updater.openReleasePage()
                }
            }
        case .idle, .upToDate:
            SettingsActionButton("检查更新", isGlass: isGlass) {
                updater.checkForUpdates(userInitiated: true)
            }
        }
    }
}

private struct MascotGridCell: View {
    @Environment(\.colorScheme) private var colorScheme
    @State private var hovering = false
    @State private var hopTrigger = 0

    let kind: MascotKind
    let selected: Bool
    let dogInk: DogInk
    let shaded: Bool
    let isGlass: Bool
    var introDelay: TimeInterval = 0
    let action: () -> Void

    var body: some View {
        Button {
            hopTrigger += 1
            action()
        } label: {
            VStack(spacing: 4) {
                AnimatedMascotThumbnail(
                    kind: kind,
                    dogInk: dogInk,
                    shaded: shaded,
                    size: CGSize(width: 38, height: 32),
                    introDelay: introDelay,
                    hovering: hovering,
                    hopTrigger: hopTrigger
                )
                Text(kind.title)
                    .font(.system(size: 11, weight: selected ? .semibold : .regular))
                    .foregroundStyle(selected ? .primary : .secondary)
                    .lineLimit(1)
            }
            .frame(maxWidth: .infinity)
            .padding(.vertical, 7)
            .padding(.horizontal, 4)
            .background(
                RoundedRectangle(cornerRadius: 10, style: .continuous)
                    .fill(cellFill)
            )
            .overlay(
                RoundedRectangle(cornerRadius: 10, style: .continuous)
                    .strokeBorder(cellStroke, lineWidth: selected ? 1.25 : 0.75)
            )
            .contentShape(RoundedRectangle(cornerRadius: 10, style: .continuous))
        }
        .buttonStyle(.plain)
        .onHover { hovering = $0 }
    }

    private var cellFill: Color {
        if selected {
            if isGlass {
                return colorScheme == .dark ? Color.white.opacity(0.18) : Color.white.opacity(0.82)
            }
            return colorScheme == .dark ? Color.white.opacity(0.14) : Color.black.opacity(0.08)
        }
        if hovering {
            return colorScheme == .dark ? Color.white.opacity(0.08) : Color.black.opacity(0.045)
        }
        return colorScheme == .dark ? Color.white.opacity(0.03) : Color.black.opacity(0.02)
    }

    private var cellStroke: Color {
        if selected {
            return colorScheme == .dark ? Color.white.opacity(0.50) : Color.black.opacity(0.38)
        }
        return hovering
            ? (colorScheme == .dark ? Color.white.opacity(0.14) : Color.black.opacity(0.10))
            : .clear
    }
}

@available(macOS 26.0, *)
private struct ActiveGlassCapsuleModifier: ViewModifier {
    let active: Bool
    let tint: Color
    let dark: Bool

    @ViewBuilder
    func body(content: Content) -> some View {
        if active {
            content
                .glassEffect(.regular.tint(tint).interactive(), in: Capsule())
                .shadow(color: .black.opacity(dark ? 0.30 : 0.13), radius: 4, y: 1.5)
        } else {
            content
        }
    }
}

// MARK: - Unified Picker (Compact 3-Row Magnetic Wheel B1 / A+ & Native NSMenu)

private struct WheelOption<Value: Hashable> {
    let value: Value
    let buttonTitle: String
    let displayValue: String
    let unit: String?
    let isMajor: Bool
}

private struct UnifiedOptionPicker<Value: Hashable>: View {
    @Environment(\.isEnabled) private var isEnabled

    let options: [WheelOption<Value>]
    @Binding var selection: Value
    let interactionStyle: PickerInteractionStyle
    let isGlass: Bool
    let wheelWidth: CGFloat

    @State private var isWheelOpen = false
    @State private var menuAnchorView: NSView?

    private var currentTitle: String {
        options.first(where: { $0.value == selection })?.buttonTitle ?? ""
    }

    var body: some View {
        Button {
            guard isEnabled else { return }
            switch interactionStyle {
            case .rulerWheel:
                isWheelOpen.toggle()
            case .nativeMenu:
                presentNativeMenu()
            }
        } label: {
            PickerCapsuleLabel(title: currentTitle, isGlass: isGlass, isActive: isWheelOpen)
        }
        .buttonStyle(.plain)
        .background(MenuAnchorBridge(anchorView: $menuAnchorView))
        .popover(isPresented: $isWheelOpen, arrowEdge: .bottom) {
            VerticalMagneticWheelPopover(
                options: options,
                selection: $selection,
                isGlass: isGlass,
                width: wheelWidth,
                close: { isWheelOpen = false }
            )
        }
        .opacity(isEnabled ? 1 : 0.45)
    }

    private func presentNativeMenu() {
        guard let anchor = menuAnchorView else { return }
        let menu = NSMenu()
        menu.autoenablesItems = false
        var selectedItem: NSMenuItem?
        for option in options {
            let item = NSMenuItem(title: option.buttonTitle, action: #selector(MenuActionTarget.select(_:)), keyEquivalent: "")
            let target = MenuActionTarget {
                if selection != option.value {
                    selection = option.value
                    NSHapticFeedbackManager.defaultPerformer.perform(.alignment, performanceTime: .now)
                }
            }
            item.target = target
            item.representedObject = target
            item.state = (option.value == selection) ? .on : .off
            if option.value == selection { selectedItem = item }
            menu.addItem(item)
        }
        menu.popUp(positioning: selectedItem, at: NSPoint(x: 0, y: anchor.bounds.height + 4), in: anchor)
    }
}

private final class MenuActionTarget: NSObject {
    let handler: () -> Void
    init(_ handler: @escaping () -> Void) { self.handler = handler }
    @objc func select(_ sender: Any?) { handler() }
}

private struct MenuAnchorBridge: NSViewRepresentable {
    @Binding var anchorView: NSView?

    func makeNSView(context: Context) -> NSView {
        let view = NSView()
        DispatchQueue.main.async { anchorView = view }
        return view
    }

    func updateNSView(_ nsView: NSView, context: Context) {
        if anchorView !== nsView {
            DispatchQueue.main.async { anchorView = nsView }
        }
    }
}

private struct MiniDialKnurlIcon: View {
    let highlighted: Bool

    var body: some View {
        VStack(alignment: .trailing, spacing: 2.0) {
            Capsule(style: .continuous)
                .frame(width: 5.0, height: 1.15)
            Capsule(style: .continuous)
                .frame(width: 8.0, height: 1.25)
            Capsule(style: .continuous)
                .frame(width: 5.0, height: 1.15)
        }
        .foregroundStyle(highlighted ? Color.primary.opacity(0.82) : Color.secondary.opacity(0.75))
        .frame(width: 9, height: 10, alignment: .trailing)
    }
}

private struct PickerCapsuleLabel: View {
    @Environment(\.colorScheme) private var colorScheme
    @State private var hovering = false

    let title: String
    let isGlass: Bool
    let isActive: Bool

    var body: some View {
        let content = HStack(spacing: 5) {
            Text(title)
                .font(.system(size: 11.5, weight: .medium))
                .monospacedDigit()
                .foregroundStyle(.primary)
                .lineLimit(1)
            Spacer(minLength: 3)
            MiniDialKnurlIcon(highlighted: hovering || isActive)
        }
        .padding(.horizontal, 9)
        .padding(.vertical, 4.5)
        .frame(width: 88, alignment: .leading)
        .contentShape(RoundedRectangle(cornerRadius: 7, style: .continuous))

        Group {
            if isGlass, #available(macOS 26.0, *) {
                let tint = colorScheme == .dark
                    ? Color.white.opacity(isActive ? 0.16 : (hovering ? 0.10 : 0.04))
                    : Color.white.opacity(isActive ? 0.65 : (hovering ? 0.45 : 0.28))
                content
                    .glassEffect(.regular.tint(tint).interactive(), in: RoundedRectangle(cornerRadius: 7, style: .continuous))
                    .overlay(
                        RoundedRectangle(cornerRadius: 7, style: .continuous)
                            .strokeBorder(
                                colorScheme == .dark ? Color.white.opacity(0.18) : Color.black.opacity(0.09),
                                lineWidth: 0.75
                            )
                    )
            } else {
                let fill = colorScheme == .dark
                    ? Color.white.opacity(isActive ? 0.16 : (hovering ? 0.12 : 0.07))
                    : Color.black.opacity(isActive ? 0.10 : (hovering ? 0.07 : 0.04))
                let stroke = colorScheme == .dark ? Color.white.opacity(0.16) : Color.black.opacity(0.13)
                content
                    .background(
                        RoundedRectangle(cornerRadius: 7, style: .continuous)
                            .fill(fill)
                    )
                    .overlay(
                        RoundedRectangle(cornerRadius: 7, style: .continuous)
                            .strokeBorder(stroke, lineWidth: 0.75)
                    )
            }
        }
        .onHover { hovering = $0 }
    }
}

private struct VerticalMagneticWheelPopover<Value: Hashable>: View {
    @Environment(\.colorScheme) private var colorScheme

    let options: [WheelOption<Value>]
    @Binding var selection: Value
    let isGlass: Bool
    let width: CGFloat
    let close: () -> Void

    @State private var dragStartIndex: Int?
    @State private var dragOffset: CGFloat = 0

    // Compact 3-row wheel: fixed center lens + 1 row above + 1 row below.
    private let rowHeight: CGFloat = 28
    private let drumHeight: CGFloat = 90

    private var selectedIndex: Int {
        options.firstIndex(where: { $0.value == selection }) ?? 0
    }

    private var selectedOption: WheelOption<Value> {
        options[selectedIndex]
    }

    var body: some View {
        ZStack {
            // Centered fixed pill lens
            Capsule(style: .continuous)
                .fill(lensFill)
                .overlay(
                    Capsule(style: .continuous)
                        .strokeBorder(lensStroke, lineWidth: 0.75)
                )
                .frame(height: 30)
                .padding(.horizontal, 7)

            // Fixed right unit balanced against the equal-width left tick column
            if let unit = selectedOption.unit {
                HStack(spacing: 0) {
                    Spacer(minLength: 0)
                    Text(unit)
                        .font(.system(size: 11, weight: .medium))
                        .foregroundStyle(.secondary)
                        .frame(width: 30, alignment: .trailing)
                }
                .padding(.horizontal, 13)
                .allowsHitTesting(false)
            }

            // Strictly 3 visible rows (offset -1, 0, +1)
            ZStack {
                ForEach(Array(options.enumerated()), id: \.offset) { idx, option in
                    let relativeSteps = CGFloat(idx - selectedIndex) + (dragOffset / rowHeight)
                    let yOffset = relativeSteps * rowHeight
                    let distance = abs(relativeSteps)
                    let isSelected = idx == selectedIndex
                    let visible = distance <= 1.35

                    if visible {
                        wheelRow(option: option, isSelected: isSelected, distance: distance)
                            .frame(height: rowHeight)
                            .offset(y: yOffset)
                            .onTapGesture {
                                if isSelected {
                                    close()
                                } else {
                                    selectIndex(idx)
                                }
                            }
                    }
                }
            }
            .animation(.spring(response: 0.22, dampingFraction: 0.80), value: selectedIndex)
            .frame(height: drumHeight)
            .clipped()
            .mask(
                LinearGradient(
                    stops: [
                        .init(color: .clear, location: 0.0),
                        .init(color: .black, location: 0.14),
                        .init(color: .black, location: 0.86),
                        .init(color: .clear, location: 1.0)
                    ],
                    startPoint: .top,
                    endPoint: .bottom
                )
            )
        }
        .frame(width: width, height: drumHeight)
        .padding(.vertical, 3)
        .contentShape(Rectangle())
        .gesture(
            DragGesture(minimumDistance: 2)
                .onChanged { value in
                    if dragStartIndex == nil {
                        dragStartIndex = selectedIndex
                    }
                    let startIdx = dragStartIndex ?? selectedIndex
                    let stepDelta = Int(round(-value.translation.height / rowHeight))
                    let targetIdx = min(max(0, startIdx + stepDelta), options.count - 1)
                    if targetIdx != selectedIndex {
                        selectIndex(targetIdx)
                    }
                    let remainder = value.translation.height + CGFloat(targetIdx - startIdx) * rowHeight
                    dragOffset = remainder * 0.25
                }
                .onEnded { _ in
                    dragStartIndex = nil
                    withAnimation(.spring(response: 0.20, dampingFraction: 0.82)) {
                        dragOffset = 0
                    }
                }
        )
        .overlay {
            VerticalScrollStepCatcher { step in
                let next = min(max(0, selectedIndex + step), options.count - 1)
                selectIndex(next)
            }
        }
        .background {
            if isGlass {
                GlassWindowBackdropView()
                    .ignoresSafeArea()
            } else {
                (colorScheme == .dark ? Color(white: 0.11) : Color(white: 0.99))
                    .ignoresSafeArea()
            }
        }
    }

    @ViewBuilder
    private func wheelRow(option: WheelOption<Value>, isSelected: Bool, distance: CGFloat) -> some View {
        let opacity = isSelected ? 1.0 : max(0.32, 0.72 - Double(max(0, distance - 1.0)) * 0.4)
        let scale: CGFloat = isSelected ? 1.0 : 0.94

        // Optically balanced 3-column symmetry
        if option.unit != nil {
            let tickW: CGFloat = option.isMajor ? (isSelected ? 11 : 9.5) : (isSelected ? 5.5 : 4.5)
            let tickH: CGFloat = isSelected ? 1.6 : 1.25
            let tickColor: Color = isSelected
                ? (colorScheme == .dark ? Color.white : Color.black)
                : (colorScheme == .dark ? Color.white.opacity(option.isMajor ? 0.55 : 0.32) : Color.black.opacity(option.isMajor ? 0.45 : 0.25))

            HStack(spacing: 0) {
                Capsule(style: .continuous)
                    .fill(tickColor)
                    .frame(width: tickW, height: tickH)
                    .frame(width: 30, alignment: .leading)

                Text(option.displayValue)
                    .font(.system(size: isSelected ? 14 : 12.5, weight: isSelected ? .semibold : .regular))
                    .monospacedDigit()
                    .foregroundStyle(isSelected ? .primary : .secondary)
                    .frame(maxWidth: .infinity, alignment: .center)
                    .lineLimit(1)

                Color.clear
                    .frame(width: 30, height: 1)
            }
            .padding(.horizontal, 13)
            .scaleEffect(scale)
            .opacity(opacity)
            .contentShape(Rectangle())
        } else {
            // Pure text item (no unit): mirrored ticks on both edges keep text dead-center
            let tickW: CGFloat = isSelected ? 7.5 : 4.5
            let tickH: CGFloat = isSelected ? 1.5 : 1.15
            let tickColor: Color = isSelected
                ? (colorScheme == .dark ? Color.white.opacity(0.85) : Color.black.opacity(0.80))
                : (colorScheme == .dark ? Color.white.opacity(0.30) : Color.black.opacity(0.24))

            HStack(spacing: 0) {
                Capsule(style: .continuous)
                    .fill(tickColor)
                    .frame(width: tickW, height: tickH)
                    .frame(width: 14, alignment: .leading)

                Text(option.displayValue)
                    .font(.system(size: isSelected ? 12.5 : 11.5, weight: isSelected ? .semibold : .regular))
                    .foregroundStyle(isSelected ? .primary : .secondary)
                    .frame(maxWidth: .infinity, alignment: .center)
                    .lineLimit(1)

                Capsule(style: .continuous)
                    .fill(tickColor)
                    .frame(width: tickW, height: tickH)
                    .frame(width: 14, alignment: .trailing)
            }
            .padding(.horizontal, 12)
            .scaleEffect(scale)
            .opacity(opacity)
            .contentShape(Rectangle())
        }
    }

    private var lensFill: Color {
        if isGlass {
            return colorScheme == .dark ? Color.white.opacity(0.14) : Color.black.opacity(0.065)
        }
        return colorScheme == .dark ? Color.white.opacity(0.11) : Color.black.opacity(0.06)
    }

    private var lensStroke: Color {
        if isGlass {
            return colorScheme == .dark ? Color.white.opacity(0.22) : Color.black.opacity(0.08)
        }
        return colorScheme == .dark ? Color.white.opacity(0.16) : Color.black.opacity(0.10)
    }

    private func selectIndex(_ index: Int) {
        guard index >= 0 && index < options.count else { return }
        let target = options[index].value
        guard target != selection else { return }
        selection = target
        NSHapticFeedbackManager.defaultPerformer.perform(.alignment, performanceTime: .now)
    }
}

private struct VerticalScrollStepCatcher: NSViewRepresentable {
    let onStep: (Int) -> Void

    func makeNSView(context: Context) -> ScrollStepView {
        let view = ScrollStepView()
        view.onStep = onStep
        return view
    }

    func updateNSView(_ nsView: ScrollStepView, context: Context) {
        nsView.onStep = onStep
    }

    final class ScrollStepView: NSView {
        var onStep: ((Int) -> Void)?
        private var accumulatedY: CGFloat = 0
        private var monitor: Any?

        override func hitTest(_ point: NSPoint) -> NSView? {
            return nil
        }

        override func viewDidMoveToWindow() {
            super.viewDidMoveToWindow()
            removeMonitor()
            guard window != nil else { return }
            monitor = NSEvent.addLocalMonitorForEvents(matching: .scrollWheel) { [weak self] event in
                guard let self, let window = self.window, event.window === window else { return event }
                let local = self.convert(event.locationInWindow, from: nil)
                guard self.bounds.contains(local) else { return event }
                let dy = event.scrollingDeltaY
                guard abs(dy) > 0.15 else { return event }
                if event.phase == .began || event.phase == .ended || event.phase == .cancelled {
                    self.accumulatedY = 0
                }
                self.accumulatedY += dy
                let threshold: CGFloat = event.hasPreciseScrollingDeltas ? 22 : 1
                if abs(self.accumulatedY) >= threshold {
                    let step = self.accumulatedY < 0 ? 1 : -1
                    self.accumulatedY = 0
                    self.onStep?(step)
                }
                return nil
            }
        }

        private func removeMonitor() {
            if let monitor { NSEvent.removeMonitor(monitor) }
            monitor = nil
        }

        deinit {
            if let monitor { NSEvent.removeMonitor(monitor) }
        }
    }
}

// MARK: - Subviews & Styled Controls

private struct SettingsStatusHeader: View {
    @ObservedObject var model: ReminderModel
    let isIsolatedTest: Bool
    let isGlass: Bool
    @Environment(\.colorScheme) private var colorScheme
    @State private var hovering = false
    @State private var anchorView: NSView?

    private var canTogglePause: Bool {
        !isIsolatedTest
            && model.hasEnabledScheduledReminder
            && !model.screenPolicy.unavailable
            && !model.fullscreenPolicy.suppressesAutomaticReminders
    }

    private var statusLine: String {
        if isIsolatedTest { return "角色测试版 · 不自动提醒" }
        if canTogglePause && model.paused && hovering { return "点击继续提醒" }
        if Bundle.main.bundleIdentifier == "local.rest-eye.beta" { return "测试版 · \(model.statusText)" }
        return model.statusText
    }

    private var statusDotColor: Color {
        if isIsolatedTest || !model.hasEnabledScheduledReminder { return .secondary }
        if model.paused || model.screenPolicy.unavailable || model.fullscreenPolicy.suppressesAutomaticReminders || model.idlePolicy.isIdle {
            return .orange
        }
        return isGlass ? .green : Color(red: 0.92, green: 0.74, blue: 0.14)
    }

    private var pillFill: Color {
        guard canTogglePause else { return .clear }
        if hovering {
            return colorScheme == .dark ? Color.white.opacity(0.12) : Color.black.opacity(0.075)
        }
        if model.paused {
            return colorScheme == .dark ? Color.orange.opacity(0.14) : Color.orange.opacity(0.11)
        }
        return colorScheme == .dark ? Color.white.opacity(0.05) : Color.black.opacity(0.035)
    }

    var body: some View {
        VStack(alignment: .leading, spacing: 5) {
            Text("给眼睛留一点休息时间")
                .font(.system(size: 16.5, weight: .semibold))
            Button {
                guard canTogglePause else { return }
                if model.paused {
                    model.resume()
                    NSHapticFeedbackManager.defaultPerformer.perform(.alignment, performanceTime: .now)
                } else {
                    presentPauseMenu()
                }
            } label: {
                HStack(spacing: 6) {
                    if model.paused && hovering {
                        Image(systemName: "play.fill")
                            .font(.system(size: 9, weight: .bold))
                            .foregroundStyle(.orange)
                    } else {
                        Circle()
                            .fill(statusDotColor)
                            .frame(width: 6.5, height: 6.5)
                    }
                    Text(statusLine)
                        .font(.system(size: 12, weight: model.paused ? .medium : .regular))
                        .foregroundStyle(model.paused ? .primary : .secondary)
                        .monospacedDigit()
                    if canTogglePause && !model.paused {
                        Image(systemName: "chevron.down")
                            .font(.system(size: 8.5, weight: .semibold))
                            .foregroundStyle(.tertiary)
                    }
                }
                .padding(.horizontal, canTogglePause ? 8 : 0)
                .padding(.vertical, canTogglePause ? 3.5 : 0)
                .background(
                    Capsule(style: .continuous)
                        .fill(pillFill)
                )
                .contentShape(Capsule())
            }
            .buttonStyle(.plain)
            .disabled(!canTogglePause)
            .background(MenuAnchorBridge(anchorView: $anchorView))
            .onHover { hovering = $0 }
        }
    }

    private func presentPauseMenu() {
        guard let anchor = anchorView else { return }
        let menu = NSMenu()
        menu.autoenablesItems = false
        for duration in PauseDuration.allCases {
            let item = NSMenuItem(title: duration.title, action: #selector(MenuActionTarget.select(_:)), keyEquivalent: "")
            let target = MenuActionTarget {
                model.pause(for: duration)
                NSHapticFeedbackManager.defaultPerformer.perform(.alignment, performanceTime: .now)
            }
            item.target = target
            item.representedObject = target
            item.isEnabled = true
            item.image = NSImage(systemSymbolName: duration.systemImage, accessibilityDescription: nil)
            menu.addItem(item)
        }
        menu.popUp(positioning: nil, at: NSPoint(x: 0, y: anchor.bounds.height + 4), in: anchor)
    }
}

private struct CollapsibleReminderCard<Content: View>: View {
    @Environment(\.colorScheme) private var colorScheme
    let title: String
    let subtitle: String?
    @Binding var isOn: Bool
    let isGlass: Bool
    let content: () -> Content

    init(
        _ title: String,
        isOn: Binding<Bool>,
        subtitle: String? = nil,
        isGlass: Bool,
        @ViewBuilder content: @escaping () -> Content
    ) {
        self.title = title
        self._isOn = isOn
        self.subtitle = subtitle
        self.isGlass = isGlass
        self.content = content
    }

    private var animatedToggle: Binding<Bool> {
        Binding(
            get: { isOn },
            set: { newValue in
                withAnimation(.spring(response: 0.30, dampingFraction: 0.88)) {
                    isOn = newValue
                }
            }
        )
    }

    var body: some View {
        VStack(alignment: .leading, spacing: 0) {
            HStack(alignment: .center, spacing: 12) {
                VStack(alignment: .leading, spacing: 2) {
                    Text(title)
                        .font(.system(size: 13.5, weight: .semibold))
                        .foregroundStyle(isOn ? .primary : .secondary)
                    if let subtitle {
                        Text(subtitle)
                            .font(.system(size: 11.5))
                            .foregroundStyle(.secondary)
                    }
                }
                Spacer(minLength: 8)
                SettingsToggle(isOn: animatedToggle, isGlass: isGlass)
            }
            .padding(.horizontal, 14)
            .padding(.vertical, 12)

            if isOn {
                VStack(alignment: .leading, spacing: 0) {
                    SettingsCardDivider(isGlass: isGlass)
                    content()
                }
                .transition(.opacity.combined(with: .move(edge: .top)))
            }
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(cardBackground)
        .clipShape(RoundedRectangle(cornerRadius: 12, style: .continuous))
        .overlay(
            RoundedRectangle(cornerRadius: 12, style: .continuous)
                .strokeBorder(cardBorderColor, lineWidth: 0.75)
        )
    }

    @ViewBuilder
    private var cardBackground: some View {
        if isGlass {
            RoundedRectangle(cornerRadius: 12, style: .continuous)
                .fill(colorScheme == .dark ? Color.white.opacity(0.08) : Color.white.opacity(0.54))
        } else {
            RoundedRectangle(cornerRadius: 12, style: .continuous)
                .fill(colorScheme == .dark ? Color(white: 0.12) : Color.white)
        }
    }

    private var cardBorderColor: Color {
        if isGlass {
            return colorScheme == .dark ? Color.white.opacity(0.14) : Color.black.opacity(0.08)
        }
        return colorScheme == .dark ? Color.white.opacity(0.10) : Color.black.opacity(0.09)
    }
}

private struct SettingsCardSection<Content: View>: View {
    @Environment(\.colorScheme) private var colorScheme
    let title: String
    let isGlass: Bool
    let content: () -> Content

    init(_ title: String, isGlass: Bool, @ViewBuilder content: @escaping () -> Content) {
        self.title = title
        self.isGlass = isGlass
        self.content = content
    }

    var body: some View {
        VStack(alignment: .leading, spacing: 6) {
            Text(title)
                .font(.system(size: 12, weight: .semibold))
                .foregroundStyle(.secondary)
                .padding(.leading, 6)

            VStack(alignment: .leading, spacing: 0) {
                content()
            }
            .frame(maxWidth: .infinity, alignment: .leading)
            .background(cardBackground)
            .clipShape(RoundedRectangle(cornerRadius: 12, style: .continuous))
            .overlay(
                RoundedRectangle(cornerRadius: 12, style: .continuous)
                    .strokeBorder(cardBorderColor, lineWidth: 0.75)
            )
        }
    }

    @ViewBuilder
    private var cardBackground: some View {
        if isGlass {
            RoundedRectangle(cornerRadius: 12, style: .continuous)
                .fill(colorScheme == .dark ? Color.white.opacity(0.08) : Color.white.opacity(0.54))
        } else {
            RoundedRectangle(cornerRadius: 12, style: .continuous)
                .fill(colorScheme == .dark ? Color(white: 0.12) : Color.white)
        }
    }

    private var cardBorderColor: Color {
        if isGlass {
            return colorScheme == .dark ? Color.white.opacity(0.18) : Color.white.opacity(0.75)
        }
        return colorScheme == .dark ? Color.white.opacity(0.11) : Color.black.opacity(0.09)
    }
}

private struct SettingsCardDivider: View {
    @Environment(\.colorScheme) private var colorScheme
    let isGlass: Bool

    var body: some View {
        Rectangle()
            .fill(
                isGlass
                    ? (colorScheme == .dark ? Color.white.opacity(0.10) : Color.black.opacity(0.07))
                    : (colorScheme == .dark ? Color.white.opacity(0.08) : Color.black.opacity(0.06))
            )
            .frame(height: 0.75)
            .padding(.horizontal, 14)
    }
}

private struct SettingsRow<Control: View>: View {
    let title: String
    let subtitle: String?
    let dimmed: Bool
    let control: () -> Control

    init(_ title: String, subtitle: String? = nil, dimmed: Bool = false, @ViewBuilder control: @escaping () -> Control) {
        self.title = title
        self.subtitle = subtitle
        self.dimmed = dimmed
        self.control = control
    }

    var body: some View {
        VStack(alignment: .leading, spacing: 5) {
            HStack(alignment: .center, spacing: 12) {
                Text(title)
                    .font(.system(size: 13))
                    .foregroundStyle(dimmed ? .secondary : .primary)
                Spacer(minLength: 8)
                control()
            }
            if let subtitle {
                Text(subtitle)
                    .font(.system(size: 11.5))
                    .foregroundStyle(.secondary)
                    .fixedSize(horizontal: false, vertical: true)
            }
        }
        .padding(.horizontal, 14)
        .padding(.vertical, 10)
    }
}

private struct SettingsSegmentControl<Value: Hashable>: View {
    @Environment(\.colorScheme) private var colorScheme
    let options: [(Value, String)]
    @Binding var selection: Value
    let isGlass: Bool

    var body: some View {
        if isGlass {
            HStack(spacing: 2) {
                ForEach(options, id: \.0) { item in
                    let active = selection == item.0
                    Button {
                        if selection != item.0 {
                            selection = item.0
                            NSHapticFeedbackManager.defaultPerformer.perform(.alignment, performanceTime: .now)
                        }
                    } label: {
                        Text(item.1)
                            .font(.system(size: 12, weight: active ? .semibold : .regular))
                            .foregroundStyle(active ? .primary : .secondary)
                            .padding(.horizontal, 9)
                            .padding(.vertical, 4)
                            .background {
                                if active {
                                    RoundedRectangle(cornerRadius: 6, style: .continuous)
                                        .fill(colorScheme == .dark ? Color.white.opacity(0.22) : Color.white.opacity(0.88))
                                        .overlay(
                                            RoundedRectangle(cornerRadius: 6, style: .continuous)
                                                .strokeBorder(colorScheme == .dark ? Color.white.opacity(0.30) : Color.white, lineWidth: 0.7)
                                        )
                                        .shadow(color: .black.opacity(colorScheme == .dark ? 0.25 : 0.11), radius: 2.5, y: 1)
                                }
                            }
                            .contentShape(RoundedRectangle(cornerRadius: 6, style: .continuous))
                    }
                    .buttonStyle(.plain)
                }
            }
            .padding(2.5)
            .background(
                RoundedRectangle(cornerRadius: 8, style: .continuous)
                    .fill(colorScheme == .dark ? Color.black.opacity(0.28) : Color.black.opacity(0.065))
            )
        } else {
            HStack(spacing: 2) {
                ForEach(options, id: \.0) { item in
                    let active = selection == item.0
                    Button {
                        if selection != item.0 {
                            selection = item.0
                            NSHapticFeedbackManager.defaultPerformer.perform(.alignment, performanceTime: .now)
                        }
                    } label: {
                        Text(item.1)
                            .font(.system(size: 12, weight: active ? .medium : .regular))
                            .foregroundStyle(active ? (colorScheme == .dark ? Color(white: 0.08) : .white) : .primary.opacity(0.82))
                            .padding(.horizontal, 9)
                            .padding(.vertical, 4)
                            .background(
                                RoundedRectangle(cornerRadius: 6, style: .continuous)
                                    .fill(active ? (colorScheme == .dark ? Color(white: 0.94) : Color(white: 0.12)) : .clear)
                            )
                            .contentShape(RoundedRectangle(cornerRadius: 6, style: .continuous))
                    }
                    .buttonStyle(.plain)
                }
            }
            .padding(2)
            .background(
                RoundedRectangle(cornerRadius: 8, style: .continuous)
                    .fill(colorScheme == .dark ? Color.white.opacity(0.08) : Color.black.opacity(0.06))
            )
        }
    }
}

private struct SettingsToggle: View {
    @Binding var isOn: Bool
    let isGlass: Bool

    var body: some View {
        if isGlass {
            Toggle("", isOn: $isOn)
                .labelsHidden()
                .toggleStyle(.switch)
                .controlSize(.small)
        } else {
            Toggle("", isOn: $isOn)
                .labelsHidden()
                .toggleStyle(MonochromeSwitchStyle())
        }
    }
}

private struct MonochromeSwitchStyle: ToggleStyle {
    @Environment(\.colorScheme) private var colorScheme
    @Environment(\.isEnabled) private var isEnabled

    func makeBody(configuration: Configuration) -> some View {
        let on = configuration.isOn
        let trackFill: Color = on
            ? (colorScheme == .dark ? Color(white: 0.94) : Color(white: 0.12))
            : (colorScheme == .dark ? Color.white.opacity(0.18) : Color.black.opacity(0.16))
        let knobFill: Color = on
            ? (colorScheme == .dark ? Color(white: 0.10) : .white)
            : .white

        Button {
            withAnimation(.easeOut(duration: 0.14)) {
                configuration.isOn.toggle()
            }
        } label: {
            ZStack(alignment: on ? .trailing : .leading) {
                Capsule(style: .continuous)
                    .fill(trackFill)
                    .frame(width: 34, height: 19)
                Circle()
                    .fill(knobFill)
                    .shadow(color: .black.opacity(0.18), radius: 1, y: 0.5)
                    .frame(width: 15, height: 15)
                    .padding(2)
            }
            .contentShape(Capsule())
        }
        .buttonStyle(.plain)
        .opacity(isEnabled ? 1 : 0.45)
    }
}

private struct SettingsActionButton: View {
    let title: String
    let isGlass: Bool
    let action: () -> Void

    init(_ title: String, isGlass: Bool, action: @escaping () -> Void) {
        self.title = title
        self.isGlass = isGlass
        self.action = action
    }

    var body: some View {
        if isGlass, #available(macOS 26.0, *) {
            Button(title, action: action)
                .buttonStyle(.glass)
                .controlSize(.small)
        } else {
            Button(title, action: action)
                .buttonStyle(MonochromeActionButtonStyle())
        }
    }
}

private struct MonochromeActionButtonStyle: ButtonStyle {
    @Environment(\.colorScheme) private var colorScheme
    @Environment(\.isEnabled) private var isEnabled
    @State private var hovering = false

    func makeBody(configuration: Configuration) -> some View {
        let baseFill = colorScheme == .dark ? Color.white.opacity(0.08) : Color.black.opacity(0.04)
        let hoverFill = colorScheme == .dark ? Color.white.opacity(0.14) : Color.black.opacity(0.08)
        let pressFill = colorScheme == .dark ? Color.white.opacity(0.20) : Color.black.opacity(0.13)
        let stroke = colorScheme == .dark ? Color.white.opacity(0.16) : Color.black.opacity(0.14)

        configuration.label
            .font(.system(size: 12, weight: .medium))
            .foregroundStyle(.primary)
            .padding(.horizontal, 10)
            .padding(.vertical, 5)
            .background(
                RoundedRectangle(cornerRadius: 7, style: .continuous)
                    .fill(configuration.isPressed ? pressFill : (hovering ? hoverFill : baseFill))
            )
            .overlay(
                RoundedRectangle(cornerRadius: 7, style: .continuous)
                    .strokeBorder(stroke, lineWidth: 0.75)
            )
            .opacity(isEnabled ? 1 : 0.45)
            .onHover { hovering = $0 }
    }
}

struct GlassWindowBackdropView: NSViewRepresentable {
    func makeNSView(context: Context) -> NSView {
        if #available(macOS 26.0, *) {
            let view = NSGlassEffectView()
            view.style = .regular
            return view
        }
        let visual = NSVisualEffectView()
        visual.material = .hudWindow
        visual.blendingMode = .behindWindow
        visual.state = .active
        return visual
    }

    func updateNSView(_ nsView: NSView, context: Context) {}
}

final class RestSettingsWindow: NSWindow {
    override func keyDown(with event: NSEvent) {
        if event.modifierFlags.contains(.command), event.charactersIgnoringModifiers == "w" {
            performClose(nil)
        } else { super.keyDown(with: event) }
    }
}

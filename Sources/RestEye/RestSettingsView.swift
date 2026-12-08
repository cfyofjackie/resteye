import AppKit
import SwiftUI

private enum SettingsTab: String, CaseIterable, Identifiable {
    case reminders, appearance
    var id: String { rawValue }
    var title: String {
        switch self {
        case .reminders: return "提醒与休息"
        case .appearance: return "外观与场景"
        }
    }
}

struct RestSettingsView: View {
    @ObservedObject var model: ReminderModel
    var previewRest: () -> Void
    var previewCat: () -> Void
    var previewNotch: () -> Void
    var previewSound: () -> Void
    var previewClosedEyes: () -> Void
    var previewCombined: () -> Void
    var previewLongBreak: () -> Void
    var previewBlink: () -> Void

    @State private var selectedTab: SettingsTab = .reminders

    private var isIsolatedTest: Bool {
        CommandLine.arguments.contains("--isolated-test")
    }

    private var statusLine: String {
        if isIsolatedTest { return "角色测试版 · 不自动提醒" }
        if Bundle.main.bundleIdentifier == "local.rest-eye.beta" { return "测试版 · \(model.statusText)" }
        return model.statusText
    }

    private var statusDotColor: Color {
        if isIsolatedTest { return .secondary }
        if model.paused || model.screenPolicy.unavailable || model.fullscreenPolicy.suppressesAutomaticReminders {
            return .orange
        }
        return .green
    }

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

    var body: some View {
        VStack(alignment: .leading, spacing: 0) {
            HStack(spacing: 14) {
                ChosenMascot(kind: model.mascot, ink: model.dogInk, shaded: model.shaded, eyeOpen: model.mascot == .bichon ? 1 : 0)
                    .frame(width: 54, height: 44)
                VStack(alignment: .leading, spacing: 4) {
                    Text("给眼睛留一点休息时间")
                        .font(.system(size: 17, weight: .semibold))
                    HStack(spacing: 6) {
                        Circle()
                            .fill(statusDotColor)
                            .frame(width: 7, height: 7)
                        Text(statusLine)
                            .font(.subheadline)
                            .foregroundStyle(.secondary)
                            .monospacedDigit()
                    }
                }
                Spacer(minLength: 0)
            }
            .padding(.horizontal, 22)
            .padding(.top, 18)
            .padding(.bottom, 12)

            Picker("", selection: $selectedTab) {
                ForEach(SettingsTab.allCases) { tab in
                    Text(tab.title).tag(tab)
                }
            }
            .labelsHidden()
            .pickerStyle(.segmented)
            .padding(.horizontal, 22)
            .padding(.bottom, 6)

            Form {
                if selectedTab == .reminders {
                    remindersSections
                } else {
                    appearanceSections
                }
            }
            .formStyle(.grouped)

            Divider()
            HStack {
                Text("设置会自动保存")
                    .font(.caption)
                    .foregroundStyle(.secondary)
                Spacer()
            }
            .padding(.horizontal, 22)
            .padding(.vertical, 10)
        }
        .frame(width: 540, height: 615)
    }

    @ViewBuilder
    private var remindersSections: some View {
        Section {
            SettingRow("提醒间隔") {
                Picker("", selection: $model.interval) {
                    ForEach([10, 20, 30, 45, 60], id: \.self) { Text("每 \($0) 分钟").tag($0) }
                }
                .labelsHidden()
                .fixedSize()
            }

            SettingRow("定时休息方式", subtitle: restActivityDescription) {
                Picker("", selection: $model.restActivity) {
                    Text("看远处").tag(EyeRestChoice.lookingAway)
                    Text("闭眼小憩").tag(EyeRestChoice.closedEyes)
                    Text("组合休息").tag(EyeRestChoice.combined)
                    Text("随机").tag(EyeRestChoice.random)
                }
                .labelsHidden()
                .pickerStyle(.segmented)
                .fixedSize()
            }

            SettingRow("望远休息时长", subtitle: "开始后移开鼠标也会继续计时，修改从下一次休息生效。", dimmed: awayDurationDisabled) {
                Picker("", selection: $model.restDuration) {
                    Text("20 秒").tag(20)
                    Text("30 秒").tag(30)
                    Text("1 分钟").tag(60)
                }
                .labelsHidden()
                .fixedSize()
                .disabled(awayDurationDisabled)
            }

            SettingRow("休息结束时轻声提示") {
                HStack(spacing: 8) {
                    Button("试听", action: previewSound)
                        .controlSize(.small)
                    Toggle("", isOn: $model.endSoundEnabled)
                        .labelsHidden()
                        .toggleStyle(.switch)
                }
            }
        } header: {
            Text("定时休息")
        }

        Section {
            SettingRow("定时提醒眨眼", subtitle: "轻提示会自行收起，不检测眨眼。") {
                HStack(spacing: 8) {
                    Button("预览", action: previewBlink)
                        .controlSize(.small)
                    Toggle("", isOn: $model.blinkEnabled)
                        .labelsHidden()
                        .toggleStyle(.switch)
                }
            }

            SettingRow("眨眼提醒间隔", dimmed: !model.blinkEnabled) {
                Picker("", selection: $model.blinkInterval) {
                    ForEach([3, 5, 10], id: \.self) { Text("每 \($0) 分钟").tag($0) }
                }
                .labelsHidden()
                .fixedSize()
                .disabled(!model.blinkEnabled)
            }
        } header: {
            Text("记得眨眨眼")
        }

        Section {
            SettingRow("离屏时长", subtitle: "主动开启，离开屏幕走动一下；不定时提醒，熄屏、锁屏或睡眠会自动取消。") {
                HStack(spacing: 8) {
                    Picker("", selection: $model.longBreakMinutes) {
                        ForEach([3, 5, 10], id: \.self) { Text("\($0) 分钟").tag($0) }
                    }
                    .labelsHidden()
                    .fixedSize()
                    Button("开始离屏休息", action: previewLongBreak)
                        .controlSize(.small)
                }
            }
        } header: {
            Text("离屏长休息")
        }
    }

    @ViewBuilder
    private var appearanceSections: some View {
        Section {
            SettingRow("陪伴角色") {
                Picker("", selection: $model.mascot) {
                    ForEach(MascotKind.allCases.filter { $0 != .bichon || $0 == model.mascot }) { mascot in
                        Text(mascot.title).tag(mascot)
                    }
                }
                .labelsHidden()
                .pickerStyle(.segmented)
                .fixedSize()
            }

            if model.mascot == .golden || model.mascot == .bichon {
                SettingRow("小狗颜色", subtitle: "黄色与小猫一致；黑白线条会随背景调整。") {
                    Picker("", selection: $model.dogInk) {
                        ForEach(DogInk.allCases) { ink in Text(ink.title).tag(ink) }
                    }
                    .labelsHidden()
                    .pickerStyle(.segmented)
                    .fixedSize()
                }
            }

            if model.mascot == .cat {
                SettingRow("小猫使用柔和立体效果") {
                    Toggle("", isOn: $model.shaded)
                        .labelsHidden()
                        .toggleStyle(.switch)
                }
            }

            SettingRow(
                "提醒位置",
                subtitle: model.placement == .notch
                    ? "\(model.mascot.title)和提醒在刘海展开。"
                    : "\(model.mascot.title)和提醒在菜单栏图标下方展开，不占用刘海。"
            ) {
                Picker("", selection: $model.placement) {
                    Text("刘海").tag(ReminderPlacement.notch)
                    Text("菜单栏").tag(ReminderPlacement.menuBar)
                }
                .labelsHidden()
                .pickerStyle(.segmented)
                .fixedSize()
            }

            SettingRow(
                model.placement == .notch ? "鼠标移到刘海时展开" : "鼠标移到菜单栏\(model.mascot.title)时展开",
                subtitle: isIsolatedTest ? "测试版关闭自动悬停，可使用下方按钮手动预览。" : nil,
                dimmed: isIsolatedTest
            ) {
                Toggle("", isOn: $model.hoverEnabled)
                    .labelsHidden()
                    .toggleStyle(.switch)
                    .disabled(isIsolatedTest)
            }

            SettingRow("菜单栏\(model.mascot.title)动作") {
                Picker("", selection: $model.animationStyle) {
                    Text("眯眼").tag(0)
                    Text("轻跳").tag(1)
                    Text("左右晃").tag(2)
                }
                .labelsHidden()
                .fixedSize()
            }
        } header: {
            Text(model.mascot == .cat ? "展示与小猫" : "展示与角色")
        }

        Section {
            SettingRow(
                "全屏时也提醒",
                subtitle: "默认开启，适合全屏工作。临时看视频时可在菜单栏选择「本次全屏暂停提醒」，退出全屏后自动恢复。"
            ) {
                Toggle("", isOn: $model.fullScreenRemindersEnabled)
                    .labelsHidden()
                    .toggleStyle(.switch)
            }

            if model.fullscreenPolicy.isFullscreen {
                HStack {
                    Spacer()
                    Button(model.fullscreenPolicy.temporarilyPaused ? "恢复本次全屏提醒" : "本次全屏暂停提醒") {
                        model.toggleFullscreenPause()
                    }
                    .controlSize(.small)
                    .disabled(!model.fullScreenRemindersEnabled)
                }
            }
        } header: {
            Text("全屏使用")
        }

        Section {
            HStack(spacing: 8) {
                Button("休息提醒", action: previewRest)
                Button("闭眼小憩", action: previewClosedEyes)
                Button("组合休息", action: previewCombined)
                Button("菜单栏动作", action: previewCat)
                Button("\(model.mascot.title)互动", action: previewNotch)
                Spacer(minLength: 0)
            }
            .controlSize(.small)
        } header: {
            Text("试一下")
        }
    }
}

private struct SettingRow<Control: View>: View {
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
                    .foregroundStyle(dimmed ? .secondary : .primary)
                Spacer(minLength: 8)
                control()
            }
            if let subtitle {
                Text(subtitle)
                    .font(.caption)
                    .foregroundStyle(.secondary)
                    .fixedSize(horizontal: false, vertical: true)
            }
        }
        .padding(.vertical, 1)
    }
}

final class RestSettingsWindow: NSWindow {
    override func keyDown(with event: NSEvent) {
        if event.modifierFlags.contains(.command), event.charactersIgnoringModifiers == "w" {
            performClose(nil)
        } else { super.keyDown(with: event) }
    }
}

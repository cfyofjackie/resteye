import AppKit
import SwiftUI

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

    var body: some View {
        VStack(alignment: .leading, spacing: 0) {
            HStack(spacing: 14) {
                ChosenMascot(kind: model.mascot, ink: model.dogInk, shaded: model.shaded, eyeOpen: model.mascot == .bichon ? 1 : 0).frame(width: 58, height: 48)
                VStack(alignment: .leading, spacing: 4) {
                    Text("给眼睛留一点休息时间").font(.system(size: 18, weight: .semibold))
                    Text(CommandLine.arguments.contains("--isolated-test") ? "角色测试版 · 不自动提醒" : (Bundle.main.bundleIdentifier == "local.rest-eye.beta" ? "测试版 · \(model.statusText)" : model.statusText))
                        .font(.subheadline).foregroundStyle(.secondary).monospacedDigit()
                }
            }.padding(.horizontal, 24).padding(.top, 20).padding(.bottom, 10)
            Form {
                Section {
                    Picker("提醒间隔", selection: $model.interval) {
                        ForEach([10, 20, 30, 45, 60], id: \.self) { Text("每 \($0) 分钟").tag($0) }
                    }
                    Picker("定时休息方式", selection: $model.restActivity) {
                        Text("看远处").tag(EyeRestChoice.lookingAway)
                        Text("闭眼小憩").tag(EyeRestChoice.closedEyes)
                        Text("组合休息").tag(EyeRestChoice.combined)
                        Text("随机").tag(EyeRestChoice.random)
                    }.pickerStyle(.segmented)
                    Text(model.restActivity == .random
                         ? "每次提醒随机选一种：看远处或闭眼小憩，也可能连续选到同一种。"
                         : (model.restActivity == .combined ? "先望远 20 秒，再自动闭眼小憩 10 秒，中途不用点击。" : (model.restActivity == .closedEyes ? "每次提醒都闭眼小憩 10 秒。" : "每次提醒都看远处，时长可在下方调整。")))
                        .font(.caption).foregroundStyle(.secondary)
                    Picker("望远休息时长", selection: $model.restDuration) {
                        Text("20 秒").tag(20)
                        Text("30 秒").tag(30)
                        Text("1 分钟").tag(60)
                    }.disabled(model.restActivity == .closedEyes || model.restActivity == .combined)
                    HStack {
                        Toggle("休息结束时轻声提示", isOn: $model.endSoundEnabled)
                        Button("试听", action: previewSound)
                    }
                    Text("开始后，移开鼠标也会继续计时。修改时长从下一次休息生效。")
                        .font(.caption).foregroundStyle(.secondary)
                    HStack {
                        Text("闭眼小憩：轻轻闭眼约 10 秒，不用用力。")
                            .font(.caption).foregroundStyle(.secondary)
                        Spacer()
                        Button("试试闭眼小憩", action: previewClosedEyes)
                        Button("试试组合休息", action: previewCombined)
                    }
                } header: { Text("提醒与休息") }
                Section {
                    Picker("离屏时长", selection: $model.longBreakMinutes) {
                        ForEach([3, 5, 10], id: \.self) { Text("\($0) 分钟").tag($0) }
                    }
                    Text("主动开启，离开屏幕走动一下。不额外定时提醒，也不加入短休息随机选择。熄屏、锁屏或睡眠会取消本次计时。")
                        .font(.caption).foregroundStyle(.secondary)
                    Button("开始离屏休息", action: previewLongBreak)
                } header: { Text("离屏长休息") }
                Section {
                    Toggle("定时提醒眨眼", isOn: $model.blinkEnabled)
                    Picker("眨眼提醒间隔", selection: $model.blinkInterval) {
                        ForEach([3, 5, 10], id: \.self) { Text("每 \($0) 分钟").tag($0) }
                    }.disabled(!model.blinkEnabled)
                    HStack {
                        Text("轻提示会自行收起，不检测眨眼。")
                            .font(.caption).foregroundStyle(.secondary)
                        Spacer()
                        Button("预览眨眼提醒", action: previewBlink)
                    }
                } header: { Text("记得眨眨眼") }
                Section {
                    Toggle("全屏时也提醒", isOn: $model.fullScreenRemindersEnabled)
                    Text("默认开启，适合全屏工作。临时看视频时，可在\(model.mascot.title)快捷菜单选择‘本次全屏暂停提醒’，退出全屏后自动恢复。")
                        .font(.caption).foregroundStyle(.secondary)
                    if model.fullscreenPolicy.isFullscreen {
                        Button(model.fullscreenPolicy.temporarilyPaused ? "恢复本次全屏提醒" : "本次全屏暂停提醒") { model.toggleFullscreenPause() }
                            .disabled(!model.fullScreenRemindersEnabled)
                    }
                } header: { Text("全屏使用") }
                Section {
                    Picker("陪伴角色", selection: $model.mascot) {
                        ForEach(MascotKind.allCases.filter { $0 != .bichon || $0 == model.mascot }) { mascot in
                            Text(mascot.title).tag(mascot)
                        }
                    }.pickerStyle(.segmented)
                    if model.mascot == .golden || model.mascot == .bichon {
                        Picker("小狗颜色", selection: $model.dogInk) {
                            ForEach(DogInk.allCases) { ink in Text(ink.title).tag(ink) }
                        }.pickerStyle(.segmented)
                        Text("黄色与小猫一致；黑白线条会随背景调整。")
                            .font(.caption).foregroundStyle(.secondary)
                    }
                    Picker("提醒位置", selection: $model.placement) {
                        Text("刘海").tag(ReminderPlacement.notch)
                        Text("菜单栏").tag(ReminderPlacement.menuBar)
                    }.pickerStyle(.segmented)
                    Text(model.placement == .notch ? "\(model.mascot.title)和提醒在刘海展开。" : "\(model.mascot.title)和提醒在菜单栏图标下方展开，不占用刘海。")
                        .font(.caption).foregroundStyle(.secondary)
                    Toggle(model.placement == .notch ? "鼠标移到刘海时展开" : "鼠标移到菜单栏\(model.mascot.title)时展开", isOn: $model.hoverEnabled)
                        .disabled(CommandLine.arguments.contains("--isolated-test"))
                    if CommandLine.arguments.contains("--isolated-test") {
                        Text("测试版关闭自动悬停，可使用下方按钮手动预览。")
                            .font(.caption).foregroundStyle(.secondary)
                    }
                    if model.placement == .notch {
                        Toggle("在刘海展开时显示休息快捷按钮", isOn: $model.showNotchShortcuts)
                    }
                    if model.mascot == .cat { Toggle("小猫使用柔和立体效果", isOn: $model.shaded) }
                    Picker("菜单栏\(model.mascot.title)动作", selection: $model.animationStyle) {
                        Text("眯眼").tag(0)
                        Text("轻跳").tag(1)
                        Text("左右晃").tag(2)
                    }
                } header: { Text(model.mascot == .cat ? "展示与小猫" : "展示与角色") }
                Section {
                    HStack(spacing: 12) {
                        Button("休息提醒", action: previewRest)
                        Button("菜单栏动作", action: previewCat)
                        Button("\(model.mascot.title)互动", action: previewNotch)
                    }
                } header: { Text("试一下") }
            }.formStyle(.grouped)
            Text("设置会自动保存")
                .font(.caption).foregroundStyle(.secondary)
                .padding(.horizontal, 24).padding(.bottom, 16)
        }
        .frame(width: 540, height: 570)
    }
}

final class RestSettingsWindow: NSWindow {
    override func keyDown(with event: NSEvent) {
        if event.modifierFlags.contains(.command), event.charactersIgnoringModifiers == "w" {
            performClose(nil)
        } else { super.keyDown(with: event) }
    }
}

import AppKit
import SwiftUI

struct OnboardingView: View {
    @ObservedObject var model: ReminderModel
    @ObservedObject var themeStore: SettingsUIThemeStore
    var onComplete: () -> Void

    @Environment(\.colorScheme) private var colorScheme
    @State private var selectedKind: MascotKind = .cat
    @State private var hoveringKind: MascotKind?
    @State private var hopTriggers: [MascotKind: Int] = [:]
    @State private var wiggleTriggers: [MascotKind: Int] = [:]
    @State private var waveCrests: [Int: Bool] = [:]
    @State private var waveRevealed = false
    @State private var headerRevealed = false
    @State private var footerRevealed = false
    @State private var finishing = false
    @State private var waveTask: Task<Void, Never>?

    private var isGlass: Bool { themeStore.theme == .liquidGlass }

    private var visibleMascots: [MascotKind] {
        MascotKind.allCases.filter { kind in
            kind != .bichon || kind == selectedKind
        }
    }

    var body: some View {
        VStack(spacing: 14) {
            VStack(spacing: 5) {
                Text("选一只陪你休息的小家伙")
                    .font(.system(size: 19, weight: .semibold))
                Text("它会住在你的刘海里，偶尔喊你歇一会儿")
                    .font(.system(size: 12.5))
                    .foregroundStyle(.secondary)
            }
            .padding(.top, 26)
            .opacity(headerRevealed && !finishing ? 1 : 0)
            .offset(y: headerRevealed ? 0 : -6)
            .animation(.spring(response: 0.36, dampingFraction: 0.84), value: headerRevealed)
            .animation(.easeOut(duration: 0.2), value: finishing)

            let columns = Array(repeating: GridItem(.flexible(), spacing: 10), count: 4)
            LazyVGrid(columns: columns, spacing: 9) {
                ForEach(Array(visibleMascots.enumerated()), id: \.element.id) { index, kind in
                    let selected = selectedKind == kind
                    let isHovering = hoveringKind == kind
                    let isCresting = waveCrests[index] == true
                    let distanceFromSelected = rippleDistance(from: kind, to: selectedKind)
                    let exitDelay = Double(distanceFromSelected) * 0.025
                    MascotGridCard(
                        kind: kind,
                        selected: selected,
                        dogInk: model.dogInk,
                        shaded: model.shaded,
                        isGlass: isGlass,
                        introDelay: 0,
                        playIntroAction: false,
                        ambientStartDelay: 1.5,
                        hovering: isHovering,
                        cresting: isCresting,
                        hopTrigger: hopTriggers[kind, default: 0],
                        wiggleTrigger: wiggleTriggers[kind, default: 0]
                    ) {
                        guard !finishing else { return }
                        selectedKind = kind
                        triggerClickRipple(at: index, kind: kind)
                        NSHapticFeedbackManager.defaultPerformer.perform(.alignment, performanceTime: .now)
                    }
                    .opacity(finishing ? (selected ? 1 : 0) : (waveRevealed ? 1 : 0.12))
                    .scaleEffect(finishing ? (selected ? 1.08 : 0.88) : (waveRevealed ? 1 : 0.88))
                    .offset(y: finishing ? (selected ? -8 : 6) : (waveRevealed ? 0 : 8))
                    .animation(
                        .easeOut(duration: 0.18).delay(finishing ? exitDelay : 0),
                        value: finishing
                    )
                    .onHover { inside in
                        if inside {
                            hoveringKind = kind
                        } else if hoveringKind == kind {
                            hoveringKind = nil
                        }
                    }
                }
            }
            .padding(.horizontal, 22)

            VStack(spacing: 10) {
                Text("别担心，之后随时可以在设置里修改")
                    .font(.system(size: 11.5))
                    .foregroundStyle(.secondary)

                Button {
                    guard !finishing else { return }
                    finishing = true
                    hopTriggers[selectedKind, default: 0] += 1
                    model.mascot = selectedKind
                    DispatchQueue.main.asyncAfter(deadline: .now() + 0.20) {
                        onComplete()
                    }
                } label: {
                    Text("就它了")
                        .font(.system(size: 13.5, weight: .semibold))
                        .foregroundStyle(isGlass ? .primary : (colorScheme == .dark ? Color(white: 0.08) : .white))
                        .frame(width: 148, height: 36)
                        .modifier(OnboardingPrimaryButtonModifier(isGlass: isGlass, dark: colorScheme == .dark))
                }
                .buttonStyle(.plain)
            }
            .padding(.top, 2)
            .padding(.bottom, 22)
            .opacity(footerRevealed && !finishing ? 1 : 0)
            .scaleEffect(footerRevealed ? 1 : 0.94)
            .offset(y: footerRevealed ? 0 : 8)
            .animation(.spring(response: 0.38, dampingFraction: 0.78), value: footerRevealed)
            .animation(.easeOut(duration: 0.2), value: finishing)
        }
        .frame(width: 496, height: 616)
        .background {
            if isGlass {
                GlassWindowBackdropView()
                    .ignoresSafeArea()
            } else {
                (colorScheme == .dark ? Color(white: 0.08) : Color(white: 0.97))
                    .ignoresSafeArea()
            }
        }
        .onAppear {
            selectedKind = .cat
            playOpeningWave()
        }
        .onDisappear {
            waveTask?.cancel()
            waveTask = nil
        }
    }

    private func playOpeningWave() {
        waveTask?.cancel()
        finishing = false
        waveCrests = [:]
        headerRevealed = true
        footerRevealed = true
        withAnimation(.easeOut(duration: 0.16)) {
            waveRevealed = true
        }

        waveTask = Task { @MainActor in
            let indices = Array(visibleMascots.indices)
            // Diagonal ripple sweeping from top-left companion to bottom-right.
            let bands = Dictionary(grouping: indices, by: { ($0 / 4) + ($0 % 4) })
            let sortedKeys = bands.keys.sorted()

            for key in sortedKeys {
                guard let group = bands[key], !Task.isCancelled else { continue }
                withAnimation(.spring(response: 0.24, dampingFraction: 0.68)) {
                    for idx in group { waveCrests[idx] = true }
                }
                Task { @MainActor in
                    do { try await Task.sleep(nanoseconds: 210_000_000) } catch { return }
                    guard !Task.isCancelled else { return }
                    withAnimation(.spring(response: 0.34, dampingFraction: 0.72)) {
                        for idx in group { waveCrests[idx] = false }
                    }
                }
                do { try await Task.sleep(nanoseconds: 105_000_000) } catch { return }
            }
        }
    }

    private func triggerClickRipple(at index: Int, kind: MascotKind) {
        hopTriggers[kind, default: 0] += 1
        let row = index / 4
        let col = index % 4
        for (i, other) in visibleMascots.enumerated() where i != index {
            let r = i / 4
            let c = i % 4
            if abs(r - row) + abs(c - col) == 1 {
                wiggleTriggers[other, default: 0] += 1
            }
        }
    }

    private func rippleDistance(from a: MascotKind, to b: MascotKind) -> Int {
        guard let ia = visibleMascots.firstIndex(of: a),
              let ib = visibleMascots.firstIndex(of: b) else { return 0 }
        return abs(ia / 4 - ib / 4) + abs(ia % 4 - ib % 4)
    }
}

private struct OnboardingPrimaryButtonModifier: ViewModifier {
    let isGlass: Bool
    let dark: Bool

    @ViewBuilder
    func body(content: Content) -> some View {
        if isGlass {
            if #available(macOS 26.0, *) {
                let tint: Color = dark ? Color.white.opacity(0.24) : Color.white.opacity(0.78)
                content
                    .glassEffect(.regular.tint(tint).interactive(), in: Capsule())
            } else {
                content
                    .background(Capsule(style: .continuous).fill(dark ? Color.white.opacity(0.22) : Color.white.opacity(0.76)))
                    .overlay(Capsule(style: .continuous).strokeBorder(dark ? Color.white.opacity(0.28) : Color.black.opacity(0.12), lineWidth: 0.75))
            }
        } else {
            content
                .background(Capsule(style: .continuous).fill(dark ? Color(white: 0.94) : Color(white: 0.12)))
        }
    }
}

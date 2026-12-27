import AppKit
import SwiftUI

struct OnboardingView: View {
    @ObservedObject var model: ReminderModel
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
                    let exitDelay = Double(distanceFromSelected) * 0.045
                    Button {
                        guard !finishing else { return }
                        selectedKind = kind
                        triggerClickRipple(at: index, kind: kind)
                        NSHapticFeedbackManager.defaultPerformer.perform(.alignment, performanceTime: .now)
                    } label: {
                        VStack(spacing: 5) {
                            AnimatedMascotThumbnail(
                                kind: kind,
                                dogInk: model.dogInk,
                                shaded: model.shaded,
                                size: CGSize(width: 44, height: 36),
                                introDelay: 0,
                                playIntroAction: false,
                                ambientStartDelay: 1.5,
                                hovering: isHovering,
                                hopTrigger: hopTriggers[kind, default: 0],
                                wiggleTrigger: wiggleTriggers[kind, default: 0]
                            )
                            Text(kind.title)
                                .font(.system(size: 11.5, weight: selected ? .semibold : .regular))
                                .foregroundStyle(selected ? .primary : .secondary)
                                .lineLimit(1)
                        }
                        .frame(maxWidth: .infinity)
                        .padding(.vertical, 8)
                        .padding(.horizontal, 4)
                        .background(
                            RoundedRectangle(cornerRadius: 12, style: .continuous)
                                .fill(cellFill(selected: selected, hovering: isHovering, cresting: isCresting))
                        )
                        .overlay(
                            RoundedRectangle(cornerRadius: 12, style: .continuous)
                                .strokeBorder(cellStroke(selected: selected, hovering: isHovering, cresting: isCresting),
                                              lineWidth: selected ? 1.4 : (isCresting ? 1.2 : 0.75))
                        )
                        .contentShape(RoundedRectangle(cornerRadius: 12, style: .continuous))
                    }
                    .buttonStyle(.plain)
                    .opacity(finishing ? (selected ? 1 : 0) : (waveRevealed ? 1 : 0.12))
                    .scaleEffect(
                        finishing
                            ? (selected ? 1.08 : 0.88)
                            : (isCresting ? 1.09 : (waveRevealed ? 1 : 0.88))
                    )
                    .offset(
                        y: finishing
                            ? (selected ? -8 : 6)
                            : (isCresting ? -10 : (waveRevealed ? 0 : 8))
                    )
                    .zIndex(isCresting ? 2 : (selected ? 1 : 0))
                    .animation(
                        .spring(response: 0.34, dampingFraction: 0.74).delay(finishing ? exitDelay : 0),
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
                    DispatchQueue.main.asyncAfter(deadline: .now() + 0.38) {
                        onComplete()
                    }
                } label: {
                    Text("就它了")
                        .font(.system(size: 13.5, weight: .semibold))
                        .foregroundStyle(colorScheme == .dark ? Color(white: 0.08) : .white)
                        .frame(width: 148, height: 36)
                        .background(
                            Capsule(style: .continuous)
                                .fill(colorScheme == .dark ? Color(white: 0.94) : Color(white: 0.12))
                        )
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
        .background(colorScheme == .dark ? Color(white: 0.08) : Color(white: 0.97))
        .onAppear {
            selectedKind = model.mascot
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

    private func cellFill(selected: Bool, hovering: Bool, cresting: Bool) -> Color {
        if cresting {
            return colorScheme == .dark ? Color.white.opacity(0.20) : Color.white
        }
        if selected {
            return colorScheme == .dark ? Color.white.opacity(0.15) : Color.black.opacity(0.08)
        }
        if hovering {
            return colorScheme == .dark ? Color.white.opacity(0.08) : Color.black.opacity(0.045)
        }
        return colorScheme == .dark ? Color.white.opacity(0.03) : Color.white
    }

    private func cellStroke(selected: Bool, hovering: Bool, cresting: Bool) -> Color {
        if cresting {
            return colorScheme == .dark ? Color.white.opacity(0.42) : Color.black.opacity(0.22)
        }
        if selected {
            return colorScheme == .dark ? Color.white.opacity(0.55) : Color.black.opacity(0.42)
        }
        if hovering {
            return colorScheme == .dark ? Color.white.opacity(0.16) : Color.black.opacity(0.12)
        }
        return colorScheme == .dark ? Color.white.opacity(0.08) : Color.black.opacity(0.07)
    }
}

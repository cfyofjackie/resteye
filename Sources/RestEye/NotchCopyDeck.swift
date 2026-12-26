import SwiftUI

struct NotchCopyPair: Equatable {
    let title: String
    let subtitle: String
    let action: String

    init(title: String, subtitle: String, action: String = "") {
        self.title = title
        self.subtitle = subtitle
        self.action = action
    }
}

struct NotchCopyDeck {
    static let idlePrompts: [String] = [
        "给眼睛放个小假",
        "眼睛还好吗？",
        "眨眨眼睛吧"
    ]

    static let finishedPrompts: [NotchCopyPair] = [
        .init(title: "这次休息计时结束了", subtitle: "还想休息的话，就再待一会儿", action: "收起来"),
        .init(title: "眼睛放松了一点", subtitle: "准备好了再继续", action: "收起来")
    ]

    static let blinkPrompts: [NotchCopyPair] = [
        .init(title: "记得眨眨眼", subtitle: "自然地闭合、睁开，放松一下", action: "知道了"),
        .init(title: "眨眨眼", subtitle: "轻闭一下再睁开", action: "收起"),
        .init(title: "给眼睛润一润", subtitle: "慢慢眨两下", action: "眨完啦")
    ]

    static let waterPrompts: [NotchCopyPair] = [
        .init(title: "喝口水吧", subtitle: "润一润嗓子，顺便喘口气", action: "好呀"),
        .init(title: "补点水啦", subtitle: "小口喝一点，别忘了自己", action: "喝好啦")
    ]

    private var lastIdleIndex: Int?
    private var lastFinishedIndex: Int?
    private var lastBlinkIndex: Int?
    private var lastWaterIndex: Int?

    mutating func nextIdle() -> String {
        let index = pickIndex(count: Self.idlePrompts.count, excluding: lastIdleIndex)
        lastIdleIndex = index
        return Self.idlePrompts[index]
    }

    mutating func nextFinished() -> NotchCopyPair {
        let index = pickIndex(count: Self.finishedPrompts.count, excluding: lastFinishedIndex)
        lastFinishedIndex = index
        return Self.finishedPrompts[index]
    }

    mutating func nextBlink() -> NotchCopyPair {
        let index = pickIndex(count: Self.blinkPrompts.count, excluding: lastBlinkIndex)
        lastBlinkIndex = index
        return Self.blinkPrompts[index]
    }

    mutating func nextWater() -> NotchCopyPair {
        let index = pickIndex(count: Self.waterPrompts.count, excluding: lastWaterIndex)
        lastWaterIndex = index
        return Self.waterPrompts[index]
    }

    private func pickIndex(count: Int, excluding previous: Int?) -> Int {
        guard count > 1 else { return 0 }
        let candidates = (0..<count).filter { $0 != previous }
        return candidates.randomElement() ?? 0
    }
}

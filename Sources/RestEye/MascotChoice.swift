import SwiftUI

enum MascotKind: String, CaseIterable, Identifiable {
    case cat, golden, beagleConcept, bichon
    var id: String { rawValue }
    var title: String {
        switch self {
        case .cat: return "小猫"
        case .golden: return "小金毛"
        case .beagleConcept: return "比格"
        case .bichon: return "比熊"
        }
    }
}

enum DogInk: String, CaseIterable, Identifiable {
    case monochrome, color
    var id: String { rawValue }
    var title: String { self == .monochrome ? "黑白" : "黄色" }
}

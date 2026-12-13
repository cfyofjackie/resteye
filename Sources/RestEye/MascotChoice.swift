import SwiftUI

enum MascotKind: String, CaseIterable, Identifiable {
    case cat, golden, beagleConcept, bichon
    case corgi, husky, frenchie, poodle, akita, pug, dalmatian, borderCollie
    case elephant, redPanda, fox, chick, koala, giantPanda, deer, tiger, lion

    var id: String { rawValue }

    var isDogPack: Bool {
        switch self {
        case .corgi, .husky, .frenchie, .poodle, .akita, .pug, .dalmatian, .borderCollie,
             .elephant, .redPanda, .fox, .chick, .koala, .giantPanda, .deer, .tiger, .lion:
            return true
        default:
            return false
        }
    }

    var title: String {
        switch self {
        case .cat: return "小猫"
        case .golden: return "小金毛"
        case .beagleConcept: return "比格"
        case .bichon: return "比熊"
        case .corgi: return "柯基"
        case .husky: return "哈士奇"
        case .frenchie: return "法斗"
        case .poodle: return "贵宾犬"
        case .akita: return "秋田犬"
        case .pug: return "巴哥犬"
        case .dalmatian: return "斑点狗"
        case .borderCollie: return "边牧"
        case .elephant: return "大象"
        case .redPanda: return "小熊猫"
        case .fox: return "狐狸"
        case .chick: return "小鸡"
        case .koala: return "考拉"
        case .giantPanda: return "大熊猫"
        case .deer: return "小鹿"
        case .tiger: return "小老虎"
        case .lion: return "小狮子"
        }
    }
}

enum DogInk: String, CaseIterable, Identifiable {
    case monochrome, color
    var id: String { rawValue }
    var title: String { self == .monochrome ? "黑白" : "黄色" }
}

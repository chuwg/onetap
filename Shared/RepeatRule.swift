import Foundation

enum RepeatRule: String, CaseIterable, Sendable {
    case daily
    case weekly

    var label: String {
        switch self {
        case .daily: "매일"
        case .weekly: "매주"
        }
    }
}

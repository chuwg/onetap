import Foundation

enum RepeatRule: String, CaseIterable, Sendable {
    case daily
    case weekly
    case firstDayOff
    case firstNight

    var label: String {
        switch self {
        case .daily: "매일"
        case .weekly: "매주"
        case .firstDayOff: "휴무 첫날마다"
        case .firstNight: "야간 첫날마다"
        }
    }
}

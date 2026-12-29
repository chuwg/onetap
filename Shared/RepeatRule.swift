import Foundation

enum RepeatRule: Hashable, Sendable {
    case daily
    case weekdays
    case weekly
    /// 그 날이 없는 달에는 말일로 온다.
    case monthly(day: Int)
    case every(days: Int)

    var isMonthly: Bool {
        if case .monthly = self { true } else { false }
    }

    var label: String {
        switch self {
        case .daily: "매일"
        case .weekdays: "평일마다"
        case .weekly: "매주"
        case .monthly(let day): "매월 \(day)일"
        case .every(let days): days % 7 == 0 ? "\(days / 7)주마다" : "\(days)일마다"
        }
    }
}

/// 저장할 때 쓰는 글자
extension RepeatRule: RawRepresentable {
    init?(rawValue: String) {
        let parts = rawValue.split(separator: ":")
        let number = parts.count == 2 ? Int(parts[1]) : nil
        switch (parts.first, number) {
        case ("daily", nil): self = .daily
        case ("weekdays", nil): self = .weekdays
        case ("weekly", nil): self = .weekly
        case ("monthly", let day?) where (1...31).contains(day): self = .monthly(day: day)
        case ("every", let days?) where days > 0: self = .every(days: days)
        default: return nil
        }
    }

    var rawValue: String {
        switch self {
        case .daily: "daily"
        case .weekdays: "weekdays"
        case .weekly: "weekly"
        case .monthly(let day): "monthly:\(day)"
        case .every(let days): "every:\(days)"
        }
    }
}

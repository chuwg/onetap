import Foundation

/// 적은 시각보다 몇 분 먼저 한 번 더 알릴지
enum EarlyReminder {
    private static let options = [10, 30, 60, 1440]

    /// 글로 적은 15분 전처럼 목록에 없는 값도 고른 상태로 보여야 한다.
    static func options(including current: Int?) -> [Int] {
        Set(options + [current].compactMap { $0 }).sorted()
    }

    static func label(_ minutes: Int) -> String { length(minutes) + " 전" }

    /// 미리 온 알림에 적는 말
    static func body(_ minutes: Int, due: Date) -> String {
        let time = due.formatted(.dateTime.hour().minute())
        return "\(minutes == 1440 ? "내일" : length(minutes) + " 뒤") \(time)에 할 일이에요"
    }

    private static func length(_ minutes: Int) -> String {
        if minutes == 1440 { return "하루" }
        if minutes % 1440 == 0 { return "\(minutes / 1440)일" }
        let (hours, rest) = (minutes / 60, minutes % 60)
        return [hours > 0 ? "\(hours)시간" : nil, rest > 0 ? "\(rest)분" : nil].compactMap { $0 }.joined(separator: " ")
    }
}

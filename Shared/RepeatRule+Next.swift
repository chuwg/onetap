import Foundation

extension RepeatRule {
    var days: Int {
        switch self {
        case .daily: 1
        case .weekly: 7
        }
    }
}

extension TaskItem {
    /// 이번 것을 끝냈을 때 다음 차례의 날짜. 밀린 차례는 건너뛰고 오늘 이후 첫 차례로 간다.
    /// 이번만 다른 날로 미뤘어도 원래 요일(repeatAnchor)을 기준으로 센다.
    func nextDue(after now: Date, clock: DayClock) -> Date? {
        guard let rule = repeatRule, let due, let day = clock.day(of: self) else { return nil }
        let calendar = clock.calendar
        let anchor = repeatAnchor ?? day
        let last = max(clock.day(of: now), anchor)
        let passed = calendar.dateComponents([.day], from: anchor, to: last).day!
        let next = calendar.date(byAdding: .day, value: (passed / rule.days + 1) * rule.days, to: anchor)!
        let shift = calendar.dateComponents([.day], from: day, to: next).day!
        return calendar.date(byAdding: .day, value: shift, to: due)
    }
}

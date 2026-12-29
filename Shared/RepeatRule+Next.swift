import Foundation

extension RepeatRule {
    /// day보다 뒤에 오는 첫 차례. 며칠·몇 주 간격은 anchor부터 센다.
    func next(after day: Date, anchor: Date, calendar: Calendar) -> Date {
        func adding(_ days: Int, to date: Date) -> Date { calendar.date(byAdding: .day, value: days, to: date)! }
        func stepping(by days: Int) -> Date {
            let passed = calendar.dateComponents([.day], from: anchor, to: day).day!
            return adding((passed / days + 1) * days, to: anchor)
        }
        switch self {
        case .daily: return adding(1, to: day)
        case .weekdays:
            var next = adding(1, to: day)
            while calendar.isDateInWeekend(next) { next = adding(1, to: next) }
            return next
        case .weekly: return stepping(by: 7)
        case .every(let days): return stepping(by: days)
        case .monthly(let target):
            var month = calendar.dateInterval(of: .month, for: day)!.start
            while true {
                let length = calendar.range(of: .day, in: .month, for: month)!.count
                let next = adding(min(target, length) - 1, to: month)
                if next > day { return next }
                month = calendar.date(byAdding: .month, value: 1, to: month)!
            }
        }
    }
}

extension TaskItem {
    /// 이번 것을 끝냈을 때 다음 차례의 날짜. 밀린 차례는 건너뛰고 오늘 이후 첫 차례로 간다.
    /// 이번만 다른 날로 미뤘어도 원래 날(repeatAnchor)을 기준으로 센다.
    func nextDue(after now: Date, clock: DayClock) -> Date? {
        guard let rule = repeatRule, let day = clock.day(of: self) else { return nil }
        let anchor = repeatAnchor ?? day
        return due(on: rule.next(after: max(clock.day(of: now), anchor), anchor: anchor, calendar: clock.calendar), clock: clock)
    }

    /// 시각은 그대로 두고 날짜만 바꾼 값
    func due(on day: Date, clock: DayClock) -> Date? {
        guard let due, let current = clock.day(of: self) else { return nil }
        let days = clock.calendar.dateComponents([.day], from: current, to: day).day!
        return clock.calendar.date(byAdding: .day, value: days, to: due)
    }
}

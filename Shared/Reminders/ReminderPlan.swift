import Foundation
import SwiftData

/// 언제 무엇을 알릴지만 정한다. 실제 예약은 Reminders가 한다.
struct ReminderPlan: Equatable, Sendable {
    let id: String
    let title: String
    let date: Date
    var body = "지금 할 시간이에요"

    /// iOS는 앱마다 64개까지만 예약해 준다.
    static let limit = 60

    @MainActor
    static func make(for tasks: [TaskItem], now: Date, clock: DayClock = DayClock()) -> [ReminderPlan] {
        let plans = tasks.flatMap { task -> [ReminderPlan] in
            guard task.completedAt == nil, task.hasTime, let due = task.due else { return [] }
            let taskID = task.token
            guard let rule = task.repeatRule, let day = clock.day(of: task) else {
                return plans(for: task, on: due, id: "\(taskID)#0", now: now)
            }
            // 이번 차례를 안 끝냈어도 오늘 것부터 다음 차례까지 다시 알린다.
            var dates = [due]
            let anchor = task.repeatAnchor ?? day
            let yesterday = clock.calendar.date(byAdding: .day, value: -1, to: clock.day(of: now))!
            var last = max(day, anchor, yesterday)
            for _ in 0..<(rule == .daily || rule == .weekdays ? 7 : 4) {
                last = rule.next(after: last, anchor: anchor, calendar: clock.calendar)
                dates.append(task.due(on: last, clock: clock)!)
            }
            dates.removeAll { $0 <= now }
            return dates.enumerated().flatMap { plans(for: task, on: $1, id: "\(taskID)#\($0)", now: now) }
        }
        return Array(plans.sorted { ($0.date, $0.id) < ($1.date, $1.id) }.prefix(limit))
    }

    /// 적은 시각에 한 번, 미리 알림을 골랐으면 그 전에 한 번 더
    @MainActor
    private static func plans(for task: TaskItem, on due: Date, id: String, now: Date) -> [ReminderPlan] {
        var plans = [ReminderPlan(id: id, title: task.title, date: due)]
        if let minutes = task.earlyMinutes {
            plans.append(ReminderPlan(
                id: id + "-early", title: task.title, date: due.addingTimeInterval(TimeInterval(-minutes * 60)),
                body: EarlyReminder.body(minutes, due: due)
            ))
        }
        return plans.filter { $0.date > now }
    }
}

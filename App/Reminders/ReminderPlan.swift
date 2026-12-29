import Foundation
import SwiftData

/// 언제 무엇을 알릴지만 정한다. 실제 예약은 Reminders가 한다.
struct ReminderPlan: Equatable, Sendable {
    let id: String
    let title: String
    let date: Date

    /// iOS는 앱마다 64개까지만 예약해 준다.
    static let limit = 60

    @MainActor
    static func make(for tasks: [TaskItem], now: Date, clock: DayClock = DayClock()) -> [ReminderPlan] {
        let plans = tasks.flatMap { task -> [ReminderPlan] in
            guard task.completedAt == nil, task.hasTime, let due = task.due else { return [] }
            let taskID = id(of: task)
            guard let rule = task.repeatRule else {
                return due > now ? [ReminderPlan(id: "\(taskID)#0", title: task.title, date: due)] : []
            }
            // 이번 차례를 안 끝냈어도 다음 차례에 다시 알린다.
            var dates = [due].filter { $0 > now }
            if var next = task.nextDue(after: now, clock: clock) {
                // 새벽 할 일은 오늘 몫을 건너뛴 다음 차례라도 이미 앞에 있을 수 있어 지난 것만 거른다.
                for _ in 0..<(rule == .daily ? 7 : 4) {
                    if next > now, !dates.contains(next) { dates.append(next) }
                    next = clock.calendar.date(byAdding: .day, value: rule.days, to: next)!
                }
            }
            let today = todayOccurrence(of: task, due: due, rule: rule, now: now, clock: clock)
            if let today, today > now, !dates.contains(today) { dates.append(today) }
            return dates.sorted().enumerated().map { ReminderPlan(id: "\(taskID)#\($0)", title: task.title, date: $1) }
        }
        return Array(plans.sorted { ($0.date, $0.id) < ($1.date, $1.id) }.prefix(limit))
    }

    /// 어제 것을 안 끝낸 "매일 9시"는 오늘 9시에도 울려야 한다.
    @MainActor
    private static func todayOccurrence(
        of task: TaskItem, due: Date, rule: RepeatRule, now: Date, clock: DayClock
    ) -> Date? {
        let calendar = clock.calendar
        guard let day = clock.day(of: task) else { return nil }
        let today = clock.day(of: now)
        let anchor = task.repeatAnchor ?? day
        guard today > day, today >= anchor,
              calendar.dateComponents([.day], from: anchor, to: today).day! % rule.days == 0 else { return nil }
        return calendar.date(byAdding: .day, value: calendar.dateComponents([.day], from: day, to: today).day!, to: due)
    }

    @MainActor
    static func id(of task: TaskItem) -> String {
        let encoder = JSONEncoder()
        encoder.outputFormatting = .sortedKeys
        let data = try? encoder.encode(task.persistentModelID)
        return data?.base64EncodedString() ?? "\(task.persistentModelID.hashValue)"
    }
}

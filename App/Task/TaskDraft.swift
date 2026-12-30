import Foundation

/// 상세 창에서 고치는 값. 저장을 누르기 전에는 할 일을 건드리지 않는다.
struct TaskDraft: Equatable {
    var title: String
    var note: String
    var hasDay: Bool
    var hasTime: Bool
    var moment: Date
    var isImportant: Bool
    var list: TaskList?
    var repeatRule: RepeatRule?
    var earlyMinutes: Int?

    init(_ task: TaskItem, now: Date = .now, clock: DayClock = DayClock()) {
        title = task.title
        note = task.note
        hasDay = task.due != nil
        hasTime = task.hasTime
        // 시간을 새로 켤 때 0시가 아니라 아침 9시부터 고르게 한다.
        let morning = { (day: Date) in clock.calendar.date(bySettingHour: 9, minute: 0, second: 0, of: day)! }
        moment = task.hasTime ? task.due! : morning(task.due ?? clock.day(of: now))
        isImportant = task.isImportant
        list = task.list
        repeatRule = task.repeatRule
        earlyMinutes = task.earlyMinutes
    }

    var trimmedTitle: String { title.trimmingCharacters(in: .whitespacesAndNewlines) }

    func apply(to task: TaskItem, clock: DayClock = DayClock()) {
        let previous = (day: clock.day(of: task), rule: task.repeatRule)
        task.title = trimmedTitle
        task.note = note.trimmingCharacters(in: .whitespacesAndNewlines)
        task.hasTime = hasDay && hasTime
        task.due = hasDay ? (hasTime ? moment : clock.calendar.startOfDay(for: moment)) : nil
        task.earlyMinutes = task.hasTime ? earlyMinutes : nil
        task.isImportant = isImportant
        task.list = list
        task.repeatRule = hasDay ? repeatRule : nil
        // 상세 창에서 날짜나 반복을 바꾸면 그날부터 새로 센다.
        if clock.day(of: task) != previous.day || task.repeatRule != previous.rule { task.repeatAnchor = nil }
    }
}

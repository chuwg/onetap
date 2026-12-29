import Foundation

/// 고른 날 하루의 할 일
struct DayTasks {
    var open: [TaskItem] = []
    var completed: [TaskItem] = []

    init(tasks: [TaskItem], day: Date, clock: DayClock = DayClock()) {
        let tasks = tasks.filter { clock.day(of: $0) == day }
        open = tasks.filter { $0.completedAt == nil }.sorted(by: TaskItem.inDayOrder)
        completed = tasks.filter { $0.completedAt != nil }.sorted { $0.completedAt! > $1.completedAt! }
    }

    static func openCounts(_ tasks: [TaskItem], clock: DayClock = DayClock()) -> [Date: Int] {
        tasks.reduce(into: [:]) { counts, task in
            guard task.completedAt == nil, let day = clock.day(of: task) else { return }
            counts[day, default: 0] += 1
        }
    }
}

extension TaskItem {
    /// 시간 있는 일은 시간순, 그다음 시간 없는 일을 중요한 것부터
    static func inDayOrder(_ a: TaskItem, _ b: TaskItem) -> Bool {
        if a.hasTime != b.hasTime { return a.hasTime }
        if a.hasTime, a.due != b.due { return a.due! < b.due! }
        if !a.hasTime, a.isImportant != b.isImportant { return a.isImportant }
        return a.createdAt < b.createdAt
    }

    /// 날짜가 빠른 것부터, 날짜 없는 것은 맨 뒤
    static func inDateOrder(_ a: TaskItem, _ b: TaskItem) -> Bool {
        switch (a.due, b.due) {
        case let (x?, y?) where x != y: x < y
        case (_?, nil): true
        case (nil, _?): false
        default: a.isImportant != b.isImportant ? a.isImportant : a.createdAt < b.createdAt
        }
    }
}

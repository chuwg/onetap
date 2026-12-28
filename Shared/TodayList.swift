import Foundation

struct TodayList {
    var overdue: [TaskItem] = []
    var timed: [TaskItem] = []
    var untimed: [TaskItem] = []
    var completed: [TaskItem] = []

    var hasOpenTasks: Bool { !(overdue.isEmpty && timed.isEmpty && untimed.isEmpty) }

    init(tasks: [TaskItem], now: Date, clock: DayClock = DayClock()) {
        let today = clock.day(of: now)
        for task in tasks {
            if let completedAt = task.completedAt {
                if clock.day(of: completedAt) == today { completed.append(task) }
                continue
            }
            guard let day = clock.day(of: task), day <= today else { continue }
            if day < today {
                overdue.append(task)
            } else if task.hasTime {
                timed.append(task)
            } else {
                untimed.append(task)
            }
        }
        overdue.sort { ($0.due!, $0.createdAt) < ($1.due!, $1.createdAt) }
        timed.sort { ($0.due!, $0.createdAt) < ($1.due!, $1.createdAt) }
        untimed.sort { a, b in
            a.isImportant != b.isImportant ? a.isImportant : a.createdAt < b.createdAt
        }
        completed.sort { $0.completedAt! > $1.completedAt! }
    }
}

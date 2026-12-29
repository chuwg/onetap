import Foundation

/// 자정이 아니라 새벽에 하루가 바뀌는 달력. 밤늦게까지 깨어 있을 때 자정이 지나도 목록이 비지 않게 한다.
struct DayClock {
    var calendar: Calendar = .current
    var startHour: Int = 4

    /// 어떤 시각이 속한 날(그 날의 0시로 표현)
    func day(of moment: Date) -> Date {
        let midnight = calendar.startOfDay(for: moment)
        guard calendar.component(.hour, from: moment) < startHour else { return midnight }
        return calendar.date(byAdding: .day, value: -1, to: midnight)!
    }

    /// 시간 없는 할 일은 날짜만 뜻하므로 하루 경계를 적용하지 않는다.
    func day(of task: TaskItem) -> Date? {
        guard let due = task.due else { return nil }
        return task.hasTime ? day(of: due) : calendar.startOfDay(for: due)
    }
}

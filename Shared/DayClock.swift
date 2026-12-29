import Foundation

/// 어떤 시각이나 할 일이 며칠 것인지 정한다. 하루는 자정에 바뀐다.
struct DayClock {
    var calendar: Calendar = .current

    /// 어떤 시각이 속한 날(그 날의 0시로 표현)
    func day(of moment: Date) -> Date {
        calendar.startOfDay(for: moment)
    }

    func day(of task: TaskItem) -> Date? {
        task.due.map(day(of:))
    }
}

#if DEBUG
import Foundation
import SwiftData
import SwiftUI

/// `-sample` 인자로 실행할 때만 쓰는 화면 확인용 데이터. 메모리에만 있어 실제 할 일을 건드리지 않는다.
enum SampleData {
    static func events(on day: Date) -> [CalendarEvents.Event] {
        guard Calendar.current.isDateInToday(day) else { return [] }
        return [CalendarEvents.Event(id: "sample", title: "가족 저녁", time: "18:00 ~ 20:00", color: Theme.saturday)]
    }

    static func makeContainer(now: Date = .now) throws -> ModelContainer {
        let container = try Store.makeContainer(inMemory: true)
        let context = ModelContext(container)
        let calendar = Calendar.current
        let today = DayClock().day(of: now)
        func at(_ hour: Int, day: Int = 0) -> Date {
            calendar.date(byAdding: .hour, value: hour, to: calendar.date(byAdding: .day, value: day, to: today)!)!
        }

        let family = TaskList(name: "가족")
        let workout = TaskList(name: "운동", order: 1, colorIndex: 1)
        context.insert(family)
        context.insert(workout)

        let done = TaskItem(title: "분리수거", due: today)
        done.completedAt = now
        for task in [
            TaskItem(title: "관리비 내기", due: at(0, day: -1)),
            TaskItem(title: "픽업게임", due: at(19), hasTime: true, list: workout),
            TaskItem(title: "병원 전화", due: at(10), hasTime: true),
            TaskItem(title: "장보기", due: today, repeatRule: .weekly),
            TaskItem(title: "학교 서류", due: today, isImportant: true, list: family),
            TaskItem(title: "세탁소 들르기", due: at(0, day: 1)),
            TaskItem(title: "베란다 정리"),
            done,
        ] {
            context.insert(task)
        }
        try context.save()
        return container
    }
}
#endif

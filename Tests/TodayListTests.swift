import Foundation
import Testing
@testable import onetap

@MainActor
struct TodayListTests {
    let clock: DayClock = {
        var calendar = Calendar(identifier: .gregorian)
        calendar.timeZone = TimeZone(identifier: "Asia/Seoul")!
        return DayClock(calendar: calendar)
    }()

    func at(_ day: Int, _ hour: Int = 0, _ minute: Int = 0) -> Date {
        clock.calendar.date(from: DateComponents(year: 2026, month: 12, day: day, hour: hour, minute: minute))!
    }

    func list(_ tasks: [TaskItem], now: Date) -> TodayList {
        TodayList(tasks: tasks, now: now, clock: clock)
    }

    @Test func 자정에_하루가_바뀐다() {
        #expect(clock.day(of: at(28, 23, 59)) == at(28))
        #expect(clock.day(of: at(29)) == at(29))
    }

    @Test func 자정이_지나면_전날_할일은_지난_할일이_된다() {
        let task = TaskItem(title: "정리", due: at(28))
        #expect(list([task], now: at(28, 23, 59)).untimed.count == 1)
        #expect(list([task], now: at(29)).overdue.count == 1)
    }

    @Test func 새벽_시각의_할일은_적힌_날짜에_속한다() {
        let task = TaskItem(title: "점검", due: at(29, 2), hasTime: true)
        #expect(!list([task], now: at(28, 22)).hasOpenTasks)
        #expect(list([task], now: at(29, 1)).timed.count == 1)
    }

    @Test func 시간순_다음에_시간_없는_할일은_중요한_것부터() {
        let late = TaskItem(title: "저녁", due: at(28, 19), hasTime: true)
        let early = TaskItem(title: "아침", due: at(28, 9), hasTime: true)
        let plain = TaskItem(title: "보통", due: at(28))
        let important = TaskItem(title: "중요", due: at(28), isImportant: true)
        let today = list([late, plain, important, early], now: at(28, 12))
        #expect(today.timed.map(\.title) == ["아침", "저녁"])
        #expect(today.untimed.map(\.title) == ["중요", "보통"])
    }

    @Test func 내일_할일과_날짜_없는_할일은_나오지_않는다() {
        let today = list([TaskItem(title: "내일", due: at(29)), TaskItem(title: "언젠가")], now: at(28, 12))
        #expect(!today.hasOpenTasks)
    }

    @Test func 오늘_끝낸_일만_완료에_나온다() {
        let done = TaskItem(title: "오늘 끝냄", due: at(28))
        done.completedAt = at(28, 10)
        let old = TaskItem(title: "어제 끝냄", due: at(27))
        old.completedAt = at(27, 10)
        let today = list([done, old], now: at(28, 12))
        #expect(today.completed.map(\.title) == ["오늘 끝냄"])
        #expect(!today.hasOpenTasks)
    }

    @Test func 반복_규칙이_보존된다() {
        for rule in [RepeatRule.daily, .weekdays, .weekly, .monthly(day: 31), .every(days: 3)] {
            #expect(TaskItem(title: "반복", repeatRule: rule).repeatRule == rule)
        }
    }
}

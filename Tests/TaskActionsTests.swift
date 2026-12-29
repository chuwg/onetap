import Foundation
import SwiftData
import Testing
@testable import onetap

@MainActor
struct TaskActionsTests {
    let container: ModelContainer
    let actions: TaskActions
    let clock: DayClock

    init() throws {
        var calendar = Calendar(identifier: .gregorian)
        calendar.timeZone = TimeZone(identifier: "Asia/Seoul")!
        clock = DayClock(calendar: calendar)
        container = try Store.makeContainer(inMemory: true)
        actions = TaskActions(context: container.mainContext, clock: clock)
    }

    func at(_ day: Int, _ hour: Int = 0) -> Date {
        clock.calendar.date(from: DateComponents(year: 2026, month: 12, day: day, hour: hour))!
    }

    func add(_ due: Date?, hasTime: Bool = false) -> TaskItem {
        let task = TaskItem(title: "할 일", due: due, hasTime: hasTime)
        container.mainContext.insert(task)
        return task
    }

    @Test func 내일로_미루면_시각이_유지된다() {
        let task = add(at(28, 19), hasTime: true)
        actions.postponeToTomorrow(task, now: at(28, 12))
        #expect(task.due == at(29, 19))
    }

    @Test func 지난_할일도_오늘_기준_내일로_간다() {
        let task = add(at(20))
        actions.postponeToTomorrow(task, now: at(28, 12))
        #expect(task.due == at(29))
    }

    @Test func 새벽_할일은_다음날_새벽으로_간다() {
        let task = add(at(29, 2), hasTime: true)
        actions.postponeToTomorrow(task, now: at(28, 22))
        #expect(task.due == at(30, 2))
    }

    @Test func 자정이_지난_야간에도_내일은_다음_날이다() {
        let task = add(at(28))
        actions.postponeToTomorrow(task, now: at(29, 1))
        #expect(task.due == at(29))
    }

    @Test func 고른_날짜로_옮기면_시각이_유지된다() {
        let task = add(at(28, 9), hasTime: true)
        actions.postpone(task, to: at(31, 15))
        #expect(task.due == at(31, 9))
    }

    @Test func 되돌리면_원래대로_저장된다() throws {
        let task = add(at(28, 19), hasTime: true)
        actions.postponeToTomorrow(task, now: at(28, 12))
        actions.undo()
        #expect(task.due == at(28, 19))
        actions.complete(task, now: at(28, 20))
        actions.undo()
        #expect(actions.notice == nil)
        let saved = try ModelContext(container).fetch(FetchDescriptor<TaskItem>())
        #expect(saved.first?.completedAt == nil)
        #expect(saved.first?.due == at(28, 19))
    }

    @Test func 상세에서_고친_값이_저장된다() throws {
        let task = add(at(28, 19), hasTime: true)
        var draft = TaskDraft(task, clock: clock)
        draft.title = "  새 제목 "
        draft.note = "메모"
        draft.hasTime = false
        #expect(task.title == "할 일", "저장 전에는 바뀌면 안 된다")
        actions.update(task, with: draft)
        let saved = try #require(try ModelContext(container).fetch(FetchDescriptor<TaskItem>()).first)
        #expect(saved.title == "새 제목")
        #expect(saved.note == "메모")
        #expect(saved.due == at(28))
        #expect(!saved.hasTime)
    }

    @Test func 날짜를_끄면_시간과_반복도_꺼진다() {
        let task = add(at(28, 19), hasTime: true)
        task.repeatRule = .daily
        var draft = TaskDraft(task, clock: clock)
        draft.hasDay = false
        actions.update(task, with: draft)
        #expect(task.due == nil)
        #expect(!task.hasTime)
        #expect(task.repeatRule == nil)
    }

    @Test func 고치지_않으면_바뀐_것이_없다() {
        for task in [add(at(28, 19), hasTime: true), add(at(28)), add(nil)] {
            let due = task.due
            TaskDraft(task, now: at(28, 12), clock: clock).apply(to: task, clock: clock)
            #expect(task.due == due)
        }
    }

    @Test func 삭제를_되돌리면_모든_값이_돌아온다() throws {
        let list = TaskList(name: "가족")
        container.mainContext.insert(list)
        let task = add(at(28, 19), hasTime: true)
        task.list = list
        task.note = "메모"
        task.isImportant = true
        task.repeatRule = .weekly
        try container.mainContext.save()
        let createdAt = task.createdAt

        actions.delete(task)
        #expect(try ModelContext(container).fetchCount(FetchDescriptor<TaskItem>()) == 0)
        actions.undo()
        let saved = try #require(try ModelContext(container).fetch(FetchDescriptor<TaskItem>()).first)
        #expect(saved.due == at(28, 19))
        #expect(saved.hasTime && saved.isImportant)
        #expect(saved.note == "메모")
        #expect(saved.repeatRule == .weekly)
        #expect(saved.list?.name == "가족")
        #expect(saved.createdAt == createdAt)
    }

    @Test func 목록을_지워도_할일은_남고_되돌리면_다시_묶인다() throws {
        actions.addList("가족", to: [])
        let list = try #require(try container.mainContext.fetch(FetchDescriptor<TaskList>()).first)
        let task = add(at(28))
        task.list = list
        try container.mainContext.save()
        actions.delete(list)
        #expect(task.list == nil)
        #expect(try ModelContext(container).fetchCount(FetchDescriptor<TaskItem>()) == 1)
        actions.undo()
        #expect(task.list?.name == "가족")
    }

    @Test func 같은_이름과_빈_이름의_목록은_만들지_않는다() throws {
        func lists() throws -> [TaskList] { try container.mainContext.fetch(FetchDescriptor<TaskList>()) }
        for name in ["가족", " 가족 ", "  ", "운동"] { actions.addList(name, to: try lists()) }
        #expect(try lists().map(\.name).sorted() == ["가족", "운동"])
        #expect(Set(try lists().map(\.colorIndex)).count == 2)
    }

    @Test func 고른_날의_할일만_순서대로_나온다() {
        let evening = add(at(29, 19), hasTime: true)
        let dawn = add(at(30, 2), hasTime: true)
        let plain = add(at(29))
        let done = add(at(29))
        done.completedAt = at(28)
        let tasks = [plain, dawn, evening, done, add(at(30)), add(nil)]
        let day = DayTasks(tasks: tasks, day: at(29), clock: clock)
        #expect(day.open == [evening, dawn, plain])
        #expect(day.completed == [done])
        #expect(DayTasks.openCounts(tasks, clock: clock) == [at(29): 3, at(30): 1])
    }

    @Test func 되돌리기는_마지막_동작에만_적용된다() throws {
        let first = add(at(28))
        let second = add(at(28))
        actions.complete(first, now: at(28, 10))
        let old = try #require(actions.notice)
        actions.complete(second, now: at(28, 11))
        actions.dismissNotice(old.id)
        #expect(actions.notice != nil, "앞 안내의 타이머가 새 안내를 지우면 안 된다")
        actions.undo()
        #expect(first.completedAt != nil)
        #expect(second.completedAt == nil)
    }
}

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

    @Test func 지난_할일을_한_번에_오늘로_옮기고_되돌린다() {
        let plain = add(at(20))
        let weekly = add(at(21, 9), hasTime: true)
        weekly.repeatRule = .weekly
        actions.moveAllToToday([plain, weekly], now: at(23, 12))
        #expect([plain.due, weekly.due] == [at(23), at(23, 9)])
        #expect(weekly.repeatAnchor == at(21))
        actions.undo()
        #expect([plain.due, weekly.due] == [at(20), at(21, 9)])
        #expect(weekly.repeatAnchor == nil)
    }

    @Test func 위젯과_알림에서_끝내도_다음_반복이_생긴다() throws {
        let task = add(.now)
        task.repeatRule = .daily
        try container.mainContext.save()
        try Store.completeOutside(task.token, in: container)
        let saved = try ModelContext(container).fetch(FetchDescriptor<TaskItem>())
        #expect(saved.filter { $0.completedAt != nil }.count == 1)
        #expect(saved.filter { $0.completedAt == nil && $0.repeatRule == .daily }.count == 1)
        Store.wasChangedOutside = false
    }

    @Test func 새벽_할일은_다음날_새벽으로_간다() {
        let task = add(at(29, 2), hasTime: true)
        actions.postponeToTomorrow(task, now: at(29, 1))
        #expect(task.due == at(30, 2))
    }

    @Test func 자정이_지나면_내일도_하루_넘어간다() {
        let task = add(at(28))
        actions.postponeToTomorrow(task, now: at(29, 1))
        #expect(task.due == at(30))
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
        let dawn = add(at(29, 2), hasTime: true)
        let plain = add(at(29))
        let done = add(at(29))
        done.completedAt = at(28)
        let tasks = [plain, dawn, evening, done, add(at(30)), add(nil)]
        let day = DayTasks(tasks: tasks, day: at(29), clock: clock)
        #expect(day.open == [dawn, evening, plain])
        #expect(day.completed == [done])
        #expect(DayTasks.openCounts(tasks, clock: clock) == [at(29): 3, at(30): 1])
    }

    // MARK: 반복 (2026-12-28은 월요일)

    func open() throws -> [TaskItem] {
        try container.mainContext.fetch(FetchDescriptor<TaskItem>()).filter { $0.completedAt == nil }
    }

    @Test func 매일_반복은_끝내면_내일_것이_생긴다() throws {
        let task = add(at(28, 9), hasTime: true)
        task.repeatRule = .daily
        task.note = "메모"
        actions.complete(task, now: at(28, 10))
        let next = try #require(try open().first)
        #expect(try open().count == 1)
        #expect(next.due == at(29, 9))
        #expect(next.repeatRule == .daily)
        #expect(next.note == "메모")
    }

    @Test func 밀린_반복은_쌓이지_않는다() throws {
        let daily = add(at(20))
        daily.repeatRule = .daily
        actions.complete(daily, now: at(28, 10))
        #expect(try open().map(\.due) == [at(29)])
    }

    @Test func 매주_반복은_미뤄도_원래_요일로_돌아온다() throws {
        let task = add(at(21))
        task.repeatRule = .weekly
        actions.postpone(task, to: at(22))
        actions.complete(task, now: at(22, 10))
        #expect(try open().map(\.due) == [at(28)])
    }

    @Test func 평일마다는_금요일_다음에_월요일로_간다() throws {
        let task = add(at(25, 9), hasTime: true)
        task.repeatRule = .weekdays
        actions.complete(task, now: at(25, 10))
        #expect(try open().map(\.due) == [at(28, 9)])
        #expect(reminders(try open(), now: at(28, 10)).prefix(5) == [at(29, 9), at(30, 9), at(31, 9), at(32, 9), at(35, 9)])
    }

    @Test func 매월_31일은_없는_달에_말일로_왔다가_돌아온다() throws {
        func day(_ month: Int, _ day: Int) -> Date {
            clock.calendar.date(from: DateComponents(year: 2027, month: month, day: day))!
        }
        let task = add(day(1, 31))
        task.repeatRule = .monthly(day: 31)
        actions.complete(task, now: day(1, 31))
        let february = try #require(try open().first)
        #expect(february.due == day(2, 28))
        actions.complete(february, now: day(2, 27))
        #expect(try open().map(\.due) == [day(3, 31)])
    }

    @Test func 며칠마다는_밀려도_간격을_지킨다() throws {
        let task = add(at(20))
        task.repeatRule = .every(days: 3)
        actions.complete(task, now: at(24, 10))
        #expect(try open().map(\.due) == [at(26)])
    }

    @Test func 미리_끝낸_반복은_그다음_차례로_간다() throws {
        let task = add(at(21))
        task.repeatRule = .weekly
        actions.complete(task, now: at(19, 10))
        #expect(try open().map(\.due) == [at(28)])
    }

    @Test func 반복_완료를_되돌리면_다음_것이_사라진다() throws {
        let task = add(at(28))
        task.repeatRule = .daily
        actions.complete(task, now: at(28, 10))
        actions.undo()
        #expect(try open() == [task])
        #expect(task.repeatRule == .daily)
    }

    @Test func 끝낸_반복을_다시_열어도_반복은_하나다() throws {
        let task = add(at(28))
        task.repeatRule = .daily
        actions.complete(task, now: at(28, 10))
        actions.reopen(task)
        actions.complete(task, now: at(28, 11))
        #expect(try open().count == 1)
    }

    @Test func 상세에서_날짜를_바꾸면_그_요일로_반복한다() throws {
        let task = add(at(21))
        task.repeatRule = .weekly
        actions.postpone(task, to: at(22))
        var draft = TaskDraft(task, clock: clock)
        draft.moment = at(23)
        actions.update(task, with: draft)
        actions.complete(task, now: at(23, 10))
        #expect(try open().map(\.due) == [at(30)])
    }

    // MARK: 알림

    func reminders(_ tasks: [TaskItem], now: Date) -> [Date] {
        ReminderPlan.make(for: tasks, now: now, clock: clock).map(\.date)
    }

    @Test func 시간이_있고_아직_안_지난_것만_알린다() {
        let done = add(at(28, 20), hasTime: true)
        done.completedAt = at(28, 9)
        let tasks = [add(at(28, 19), hasTime: true), add(at(28, 8), hasTime: true), add(at(28)), add(nil), done]
        #expect(reminders(tasks, now: at(28, 10)) == [at(28, 19)])
    }

    @Test func 안_끝낸_매일_반복은_오늘도_다시_알린다() {
        let task = add(at(20, 9), hasTime: true)
        task.repeatRule = .daily
        #expect(Array(reminders([task], now: at(24, 8)).prefix(3)) == [at(24, 9), at(25, 9), at(26, 9)])
        #expect(reminders([task], now: at(24, 10)).first == at(25, 9))
    }

    @Test func 매주_반복은_같은_요일에만_알린다() {
        let task = add(at(7, 9), hasTime: true)
        task.repeatRule = .weekly
        #expect(Array(reminders([task], now: at(10, 8)).prefix(3)) == [at(14, 9), at(21, 9), at(28, 9)])
    }

    @Test func 미리_알림은_적은_시각_알림과_함께_온다() {
        let task = add(at(28, 19), hasTime: true)
        task.earlyMinutes = 60
        #expect(reminders([task], now: at(28, 10)) == [at(28, 18), at(28, 19)])
        #expect(reminders([task], now: at(28, 18)) == [at(28, 19)])
        let ids = ReminderPlan.make(for: [task], now: at(28, 10), clock: clock).map(\.id)
        #expect(Set(ids).count == 2 && ids.allSatisfy { $0.hasPrefix(task.token + "#") })
    }

    @Test func 반복하면_미리_알림도_이어진다() throws {
        let task = add(at(28, 19), hasTime: true)
        task.repeatRule = .daily
        task.earlyMinutes = 1440
        #expect(Array(reminders([task], now: at(28, 10)).prefix(3)) == [at(28, 19), at(28, 19), at(29, 19)])
        actions.complete(task, now: at(28, 20))
        #expect(try open().map(\.earlyMinutes) == [1440])
    }

    @Test func 시간을_끄면_미리_알림도_없어진다() {
        let task = add(at(28, 19), hasTime: true)
        task.earlyMinutes = 10
        var draft = TaskDraft(task, clock: clock)
        #expect(draft.earlyMinutes == 10)
        draft.hasTime = false
        actions.update(task, with: draft)
        #expect(task.earlyMinutes == nil)
    }

    @Test func 알림은_가까운_것부터_60개까지만_예약한다() {
        let tasks = (0..<80).map { add(at(28, 10).addingTimeInterval(Double(80 - $0) * 60), hasTime: true) }
        let dates = reminders(tasks, now: at(28, 9))
        #expect(dates.count == 60)
        #expect(dates.first == at(28, 10).addingTimeInterval(60))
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

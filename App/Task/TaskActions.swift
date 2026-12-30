import Foundation
import Observation
import SwiftData
import SwiftUI
import WidgetKit

/// 끝내기·미루기와 바로 직전 동작의 되돌리기. 모든 화면이 같은 동작을 쓴다.
@MainActor
@Observable
final class TaskActions {
    struct Notice: Identifiable {
        let id = UUID()
        let message: String
        let undo: (() -> Void)?
    }

    private(set) var notice: Notice?
    private(set) var completionCount = 0
    /// 저장이 끝날 때마다 불린다.
    var onSave: () -> Void = {}
    private let context: ModelContext
    private let clock: DayClock

    init(context: ModelContext, clock: DayClock = DayClock()) {
        self.context = context
        self.clock = clock
    }

    func complete(_ task: TaskItem, now: Date = .now) {
        let rule = task.repeatRule
        let next = task.complete(in: context, now: now, clock: clock)
        guard save() else { return }
        completionCount += 1
        notice = Notice(message: "완료했어요") { [weak self] in
            task.completedAt = nil
            task.repeatRule = rule
            if let next { self?.context.delete(next) }
            self?.save()
        }
    }

    func reopen(_ task: TaskItem) {
        task.completedAt = nil
        guard save() else { return }
        notice = nil
    }

    func add(_ result: QuickAddResult, lists: [TaskList]) -> Bool {
        let list = result.listName.map { name in
            lists.first { $0.name == name } ?? TaskList.next(name, after: lists)
        }
        let task = TaskItem(
            title: result.title, due: result.due, hasTime: result.hasTime, isImportant: result.isImportant,
            repeatRule: result.repeatRule
        )
        task.earlyMinutes = result.hasTime ? result.earlyMinutes : nil
        context.insert(task)
        task.list = list
        return save()
    }

    func update(_ task: TaskItem, with draft: TaskDraft) {
        draft.apply(to: task, clock: clock)
        save()
    }

    func delete(_ task: TaskItem) {
        let copy = task.copy()
        let list = task.list
        context.delete(task)
        guard save() else { return }
        notice = Notice(message: "삭제했어요") { [weak self] in
            self?.context.insert(copy)
            copy.list = list
            self?.save()
        }
    }

    func postponeToTomorrow(_ task: TaskItem, now: Date = .now) {
        let tomorrow = clock.calendar.date(byAdding: .day, value: 1, to: clock.day(of: now))!
        postpone(task, to: tomorrow, message: "내일로 옮겼어요")
    }

    func moveToToday(_ task: TaskItem, now: Date = .now) {
        postpone(task, to: clock.day(of: now), message: "오늘로 옮겼어요")
    }

    /// 지난 할 일을 한 번에 오늘로 옮긴다. 적어 둔 시각은 그대로 둔다.
    func moveAllToToday(_ tasks: [TaskItem], now: Date = .now) {
        let previous = tasks.map { (task: $0, due: $0.due, anchor: $0.repeatAnchor) }
        for task in tasks { move(task, to: clock.day(of: now)) }
        guard save() else { return }
        notice = Notice(message: "\(tasks.count)개를 오늘로 옮겼어요") { [weak self] in
            for item in previous {
                item.task.due = item.due
                item.task.repeatAnchor = item.anchor
            }
            self?.save()
        }
    }

    /// 날짜가 없는 일도 오늘로 당겨 올 수 있는 일로 본다.
    func isAfterToday(_ task: TaskItem, now: Date = .now) -> Bool {
        clock.day(of: task).map { $0 > clock.day(of: now) } ?? true
    }

    func postpone(_ task: TaskItem, to day: Date) {
        postpone(task, to: day, message: "\(day.formatted(.dateTime.month().day().weekday()))로 옮겼어요")
    }

    // MARK: 목록

    func addList(_ name: String, to lists: [TaskList]) {
        guard let name = newName(name, among: lists) else { return }
        context.insert(TaskList.next(name, after: lists))
        save()
    }

    func rename(_ list: TaskList, to name: String, among lists: [TaskList]) {
        guard let name = newName(name, among: lists.filter { $0 != list }) else { return }
        list.name = name
        save()
    }

    func move(_ lists: [TaskList], from source: IndexSet, to destination: Int) {
        var lists = lists
        lists.move(fromOffsets: source, toOffset: destination)
        for (order, list) in lists.enumerated() { list.order = order }
        save()
    }

    /// 목록만 없애고 안에 있던 할 일은 남긴다.
    func delete(_ list: TaskList) {
        let copy = TaskList(name: list.name, order: list.order, colorIndex: list.colorIndex)
        let items = list.items ?? []
        context.delete(list)
        guard save() else { return }
        notice = Notice(message: "목록만 지웠어요") { [weak self] in
            self?.context.insert(copy)
            for item in items where !item.isDeleted { item.list = copy }
            self?.save()
        }
    }

    private func newName(_ name: String, among lists: [TaskList]) -> String? {
        let name = name.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !name.isEmpty else { return nil }
        if lists.contains(where: { $0.name == name }) {
            notice = Notice(message: "이미 있는 목록이에요", undo: nil)
            return nil
        }
        return name
    }

    func undo() {
        let action = notice?.undo
        notice = nil
        action?()
    }

    func dismissNotice(_ id: Notice.ID) {
        if notice?.id == id { notice = nil }
    }

    private func postpone(_ task: TaskItem, to day: Date, message: String) {
        let previous = (due: task.due, anchor: task.repeatAnchor)
        move(task, to: day)
        guard save() else { return }
        notice = Notice(message: message) { [weak self] in
            task.due = previous.due
            task.repeatAnchor = previous.anchor
            self?.save()
        }
    }

    private func move(_ task: TaskItem, to day: Date) {
        if task.repeatRule != nil, task.repeatAnchor == nil { task.repeatAnchor = clock.day(of: task) }
        task.due = moved(task, to: day)
    }

    /// 날짜 차이만큼 옮겨서 시각을 지킨다.
    private func moved(_ task: TaskItem, to day: Date) -> Date {
        let target = clock.calendar.startOfDay(for: day)
        guard let due = task.due, let current = clock.day(of: task) else { return target }
        let days = clock.calendar.dateComponents([.day], from: current, to: target).day!
        return clock.calendar.date(byAdding: .day, value: days, to: due)!
    }

    @discardableResult
    private func save() -> Bool {
        do {
            try context.save()
        } catch {
            context.rollback()
            notice = Notice(message: "저장하지 못했어요", undo: nil)
            return false
        }
        WidgetCenter.shared.reloadAllTimelines()
        onSave()
        return true
    }
}

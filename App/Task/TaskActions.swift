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
    private let context: ModelContext
    private let clock: DayClock

    init(context: ModelContext, clock: DayClock = DayClock()) {
        self.context = context
        self.clock = clock
    }

    func complete(_ task: TaskItem, now: Date = .now) {
        task.completedAt = now
        guard save() else { return }
        completionCount += 1
        notice = Notice(message: "완료했어요") { [weak self] in
            task.completedAt = nil
            self?.save()
        }
    }

    func reopen(_ task: TaskItem) {
        task.completedAt = nil
        guard save() else { return }
        notice = nil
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
        let previous = task.due
        task.due = moved(task, to: day)
        guard save() else { return }
        notice = Notice(message: message) { [weak self] in
            task.due = previous
            self?.save()
        }
    }

    /// 날짜 차이만큼 옮겨서 시각을 지킨다. 새벽 2시 할 일도 전날 몫이라는 관계가 유지된다.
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
        return true
    }
}

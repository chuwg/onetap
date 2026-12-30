import Observation
import SwiftData
import SwiftUI
import WidgetKit

/// 앱이 켜져 있는 동안 하나만 있는 것들. 알림 버튼과 단축어는 화면 없이도 실행되므로 화면보다 먼저 만든다.
@MainActor
@Observable
final class AppModel {
    private(set) var context: ModelContext
    let router = Router()
    let reminders: Reminders
    let calendar: CalendarEvents
    private(set) var backup: CloudBackup!
    private let container: ModelContainer

    /// 예시 데이터로 볼 때는 실제 알림·캘린더·iCloud를 건드리지 않는다.
    init(container: ModelContainer, isSample: Bool) {
        self.container = container
        context = container.mainContext
        reminders = Reminders(container: container, isEnabled: !isSample)
        #if DEBUG
        calendar = isSample ? CalendarEvents(samples: { SampleData.events(on: $0) }) : CalendarEvents()
        #else
        calendar = CalendarEvents()
        #endif
        backup = CloudBackup(isEnabled: !isSample) { [weak self] in self?.readImported() }
        reminders.startHandlingActions { [weak self] in self?.readOutsideChanges() }
    }

    /// 위젯·알림·단축어에서 바꾼 것을 화면에도 보이게 처음부터 다시 읽는다.
    func readOutsideChanges() {
        guard Store.wasChangedOutside else { return }
        Store.wasChangedOutside = false
        router.closeSheets()
        context = ModelContext(container)
    }

    func addOutside(_ result: QuickAddResult) async -> Bool {
        let context = ModelContext(container)
        let lists = (try? context.fetch(FetchDescriptor<TaskList>())) ?? []
        guard TaskActions(context: context).add(result, lists: lists) else { return false }
        Store.wasChangedOutside = true
        readOutsideChanges()
        await reminders.refresh(mayAsk: false)?.value
        return true
    }

    func openQuickAdd() {
        readOutsideChanges()
        router.closeSheets()
        router.adding = Router.Adding()
    }

    /// iCloud에서 받아 온 것이 화면과 다를 때만 다시 읽는다. 매번 하면 보던 자리를 잃는다.
    private func readImported() {
        let fresh = ModelContext(container)
        guard snapshot(fresh) != snapshot(context) else { return }
        reminders.refresh(mayAsk: false)
        WidgetCenter.shared.reloadAllTimelines()
        if router.hasSheet {
            // 고치던 창을 닫지 않고, 다음에 앱으로 돌아올 때 읽는다.
            Store.wasChangedOutside = true
        } else {
            context = fresh
        }
    }

    private func snapshot(_ context: ModelContext) -> Set<[String]> {
        let tasks = (try? context.fetch(FetchDescriptor<TaskItem>())) ?? []
        let lists = (try? context.fetch(FetchDescriptor<TaskList>())) ?? []
        return Set(tasks.map {
            [
                $0.token, $0.title, $0.note, "\($0.due?.timeIntervalSince1970 ?? 0)", "\($0.hasTime)", "\($0.isImportant)",
                "\($0.completedAt?.timeIntervalSince1970 ?? 0)", $0.repeatRule?.rawValue ?? "", $0.list?.name ?? "",
                "\($0.earlyMinutes ?? 0)",
            ]
        } + lists.map { ["\($0.persistentModelID.hashValue)", $0.name, "\($0.order)", "\($0.colorIndex)"] })
    }
}

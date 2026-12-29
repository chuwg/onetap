import SwiftData
import SwiftUI

struct TaskListView: View {
    @Environment(Router.self) private var router
    @Query private var tasks: [TaskItem]
    let destination: ListDestination

    private let clock = DayClock()

    private var visible: [TaskItem] {
        switch destination {
        case .someday: tasks.filter { $0.due == nil }
        case .list(let list): tasks.filter { $0.list == list }
        }
    }

    private var isSomeday: Bool { destination == .someday }

    var body: some View {
        let open = visible.filter { $0.completedAt == nil }.sorted(by: TaskItem.inDateOrder)
        let completed = visible.filter { $0.completedAt != nil }.sorted { $0.completedAt! > $1.completedAt! }
        List {
            if open.isEmpty {
                EmptyMessage(
                    mood: completed.isEmpty ? .sleepy : .happy,
                    title: completed.isEmpty ? "아직 비어 있어요" : "모두 끝냈어요",
                    detail: isSomeday ? "날짜를 정하지 않은 일을 여기에 모아 둬요" : nil
                )
            } else {
                Section {
                    ForEach(open) { task in
                        TaskRow(
                            task: task, showsDate: true, isOverdue: clock.day(of: task).map { $0 < router.today } ?? false,
                            showsList: isSomeday
                        )
                    }
                }
            }
            CompletedSection(tasks: completed, showsList: isSomeday)
        }
        .warmList()
        .addBar {
            switch destination {
            case .someday: Router.Adding(fallback: .someday)
            case .list(let list): Router.Adding(list: list)
            }
        }
        .navigationTitle(title)
    }

    private var title: String {
        switch destination {
        case .someday: "언젠가"
        case .list(let list): list.name
        }
    }
}

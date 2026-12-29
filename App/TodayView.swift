import SwiftData
import SwiftUI

struct TodayView: View {
    @Environment(TaskActions.self) private var actions
    @Query private var tasks: [TaskItem]
    @State private var showsCompleted = false
    @State private var postponing: TaskItem?
    @State private var editing: TaskItem?
    @State private var deleting: TaskItem?

    private let clock = DayClock()

    var body: some View {
        NavigationStack {
            TimelineView(.everyMinute) { timeline in
                content(TodayList(tasks: tasks, now: timeline.date))
            }
            .navigationTitle("오늘")
        }
        // 창이 닫힌 뒤에 지워야 되돌리기 안내가 3초 다 보인다.
        .sheet(item: $editing, onDismiss: deletePending) { task in
            TaskDetailView(task: task) { deleting = task }
        }
        .sheet(item: $postponing) { task in
            PostponeSheet(title: task.title, initialDay: tomorrow) { day in
                withAnimation { actions.postpone(task, to: day) }
            }
        }
    }

    private func content(_ today: TodayList) -> some View {
        List {
            if !today.overdue.isEmpty {
                Section("지난 할 일") { rows(today.overdue, showsDate: true) }
            }
            if !today.timed.isEmpty || !today.untimed.isEmpty {
                Section { rows(today.timed + today.untimed) }
            }
            if !today.completed.isEmpty {
                Section {
                    DisclosureGroup("완료 \(today.completed.count)개", isExpanded: $showsCompleted) {
                        rows(today.completed)
                    }
                    .foregroundStyle(.secondary)
                }
            }
        }
        .overlay {
            if !today.hasOpenTasks && !showsCompleted {
                ContentUnavailableView("할 일이 없어요", systemImage: "checkmark.circle")
                    .allowsHitTesting(false)
            }
        }
    }

    private func rows(_ tasks: [TaskItem], showsDate: Bool = false) -> some View {
        ForEach(tasks) { task in
            TaskRow(task: task, showsDate: showsDate, onToggle: { toggle(task) }, onOpen: { editing = task })
                .swipeActions(edge: .leading) {
                    Button(
                        task.completedAt == nil ? "완료" : "완료 취소",
                        systemImage: task.completedAt == nil ? "checkmark" : "arrow.uturn.backward"
                    ) { toggle(task) }
                    .tint(.green)
                }
                .swipeActions(edge: .trailing) {
                    if task.completedAt == nil {
                        Button("내일", systemImage: "sunrise") {
                            withAnimation { actions.postponeToTomorrow(task) }
                        }
                        .tint(.orange)
                        Button("날짜", systemImage: "calendar") { postponing = task }
                            .tint(.blue)
                    }
                }
        }
    }

    private var tomorrow: Date {
        clock.calendar.date(byAdding: .day, value: 1, to: clock.day(of: .now))!
    }

    private func deletePending() {
        guard let task = deleting else { return }
        deleting = nil
        withAnimation { actions.delete(task) }
    }

    private func toggle(_ task: TaskItem) {
        withAnimation {
            if task.completedAt == nil {
                actions.complete(task)
            } else {
                actions.reopen(task)
            }
        }
    }
}

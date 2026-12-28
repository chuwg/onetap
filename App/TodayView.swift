import SwiftData
import SwiftUI
import WidgetKit

struct TodayView: View {
    @Environment(\.modelContext) private var context
    @Query private var tasks: [TaskItem]
    @State private var showsCompleted = false

    var body: some View {
        NavigationStack {
            TimelineView(.everyMinute) { timeline in
                content(TodayList(tasks: tasks, now: timeline.date))
            }
            .navigationTitle("오늘")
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
            TaskRow(task: task, showsDate: showsDate) { toggle(task) }
        }
    }

    private func toggle(_ task: TaskItem) {
        withAnimation {
            task.completedAt = task.completedAt == nil ? .now : nil
        }
        try? context.save()
        WidgetCenter.shared.reloadAllTimelines()
    }
}

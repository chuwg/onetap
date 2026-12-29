import SwiftData
import SwiftUI

struct UpcomingView: View {
    @Environment(TaskActions.self) private var actions
    @Query private var tasks: [TaskItem]
    @State private var selected = DayClock().day(of: .now)

    private let clock = DayClock()

    var body: some View {
        let day = DayTasks(tasks: tasks, day: selected, clock: clock)
        NavigationStack {
            VStack(spacing: 0) {
                CalendarStrip(
                    selected: $selected, openCounts: DayTasks.openCounts(tasks, clock: clock), onDrop: move
                )
                List {
                    Section(selected.formatted(.dateTime.month().day().weekday(.wide))) {
                        if day.open.isEmpty {
                            EmptyMessage(
                                mood: day.completed.isEmpty ? .sleepy : .happy,
                                title: day.completed.isEmpty ? "비어 있는 날이에요" : "이날 할 일을 다 끝냈어요"
                            )
                        }
                        ForEach(day.open) { task in
                            TaskRow(task: task).draggable(TaskReference(task))
                        }
                    }
                    CompletedSection(tasks: day.completed)
                }
                .warmList()
            }
            .background(Theme.background)
            .addBar { [selected] in Router.Adding(fallback: .day(selected)) }
            .toolbar(.hidden, for: .navigationBar)
        }
    }

    private func move(_ reference: TaskReference, to day: Date) -> Bool {
        guard let task = tasks.first(where: { $0.persistentModelID == reference.id }),
              clock.day(of: task) != day else { return false }
        withAnimation { actions.postpone(task, to: day) }
        return true
    }
}

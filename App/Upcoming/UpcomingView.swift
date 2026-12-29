import SwiftData
import SwiftUI

struct UpcomingView: View {
    @Environment(TaskActions.self) private var actions
    @Query private var tasks: [TaskItem]
    @Environment(Router.self) private var router
    @Environment(CalendarEvents.self) private var calendar
    /// 비어 있으면 오늘을 따라간다.
    @State private var picked: Date?

    private let clock = DayClock()
    private var selected: Date { picked ?? router.today }
    private var selection: Binding<Date> {
        Binding { selected } set: { picked = $0 == router.today ? nil : $0 }
    }

    var body: some View {
        let day = DayTasks(tasks: tasks, day: selected, clock: clock)
        NavigationStack {
            VStack(spacing: 0) {
                CalendarStrip(
                    selected: selection, today: router.today, openCounts: DayTasks.openCounts(tasks, clock: clock), onDrop: move
                )
                List {
                    Section(selected.formatted(.dateTime.month().day().weekday(.wide))) {
                        let events = calendar.events(on: selected)
                        ForEach(events) { EventRow(event: $0) }
                        if day.open.isEmpty, events.isEmpty || !day.completed.isEmpty {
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
            .task(id: CalendarDay(day: selected, isOn: calendar.isOn)) { calendar.load(selected) }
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

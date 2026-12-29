import SwiftData
import SwiftUI

struct TodayView: View {
    @Environment(TaskActions.self) private var actions
    @Environment(Router.self) private var router
    @Environment(CalendarEvents.self) private var calendar
    @Query private var tasks: [TaskItem]

    var body: some View {
        NavigationStack {
            TimelineView(.everyMinute) { timeline in
                content(TodayList(tasks: tasks, now: timeline.date), now: timeline.date)
            }
            .navigationTitle("오늘")
            .toolbar {
                Button("설정", systemImage: "gearshape") { router.isShowingSettings = true }
            }
        }
    }

    private func content(_ today: TodayList, now: Date) -> some View {
        List {
            if today.hasOpenTasks {
                greeting(today, now: now)
            } else if today.completed.isEmpty {
                EmptyMessage(mood: .sleepy, title: "오늘은 할 일이 없어요", detail: "떠오르는 일이 있으면 + 를 눌러 적어 두세요")
            } else {
                EmptyMessage(mood: .happy, title: "오늘 할 일을 다 끝냈어요", detail: "남은 시간은 푹 쉬어요")
            }
            if !today.overdue.isEmpty {
                Section {
                    ForEach(today.overdue) { TaskRow(task: $0, showsDate: true, isOverdue: true) }
                } header: {
                    HStack {
                        Text("지난 할 일")
                        Spacer()
                        Button("모두 오늘로") { withAnimation { actions.moveAllToToday(today.overdue) } }
                            .font(.subheadline.bold())
                            .foregroundStyle(Theme.accent)
                            .frame(minHeight: 44)
                            .contentShape(.rect)
                    }
                    .textCase(nil)
                }
            }
            let events = calendar.events(on: DayClock().day(of: now))
            if !events.isEmpty {
                Section("일정") { ForEach(events) { EventRow(event: $0) } }
            }
            if !today.timed.isEmpty || !today.untimed.isEmpty {
                Section {
                    ForEach(today.timed + today.untimed) { TaskRow(task: $0) }
                }
            }
            CompletedSection(tasks: today.completed)
        }
        .warmList()
        .addBar()
        .task(id: CalendarDay(day: DayClock().day(of: now), isOn: calendar.isOn)) { calendar.load(DayClock().day(of: now)) }
    }

    private func greeting(_ today: TodayList, now: Date) -> some View {
        let count = today.overdue.count + today.timed.count + today.untimed.count
        return HStack(spacing: 12) {
            Buddy(mood: .calm)
            VStack(alignment: .leading, spacing: 2) {
                Text(DayClock().day(of: now).formatted(.dateTime.month().day().weekday(.wide)))
                    .font(.headline)
                    .foregroundStyle(Theme.ink)
                Text("할 일이 \(count)개 남았어요")
                    .font(.subheadline)
                    .foregroundStyle(Theme.subInk)
            }
        }
        .accessibilityElement(children: .combine)
        .listRowInsets(EdgeInsets(top: 0, leading: 4, bottom: 0, trailing: 0))
        .listRowBackground(Color.clear)
        .listRowSeparator(.hidden)
    }
}

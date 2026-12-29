import SwiftData
import SwiftUI

struct RootView: View {
    @Environment(\.scenePhase) private var scenePhase
    @State private var actions: TaskActions
    private let reminders: Reminders
    @Bindable private var router: Router
    @State private var deleting: TaskItem?

    init(context: ModelContext, router: Router, reminders: Reminders) {
        self.reminders = reminders
        self.router = router
        _actions = State(initialValue: TaskActions(context: context))
    }

    var body: some View {
        TabView(selection: $router.tab) {
            TodayView().tabItem { Label("오늘", systemImage: "sun.max") }.tag(Router.Tab.today)
            UpcomingView().tabItem { Label("예정", systemImage: "calendar") }.tag(Router.Tab.upcoming)
            ListsView().tabItem { Label("목록", systemImage: "tray.full") }.tag(Router.Tab.lists)
        }
        .sheet(item: $router.adding) { QuickAddView(adding: $0) }
        // 창이 닫힌 뒤에 지워야 되돌리기 안내가 3초 다 보인다.
        .sheet(item: $router.editing, onDismiss: deletePending) { task in
            TaskDetailView(task: task) { deleting = task }
        }
        .sheet(item: $router.postponing) { task in
            PostponeSheet(title: task.title) { day in
                withAnimation { actions.postpone(task, to: day) }
            }
        }
        .sheet(isPresented: $router.isShowingSettings) { SettingsView() }
        .task(id: actions.notice?.id) {
            guard let notice = actions.notice else { return }
            AccessibilityNotification.Announcement(notice.message).post()
            try? await Task.sleep(for: .seconds(3))
            guard !Task.isCancelled else { return }
            withAnimation { actions.dismissNotice(notice.id) }
        }
        .sensoryFeedback(.success, trigger: actions.completionCount)
        .environment(actions)
        .environment(router)
        .environment(reminders)
        .onAppear { actions.onSave = { [reminders] in reminders.refresh(mayAsk: true) } }
        .onChange(of: scenePhase, initial: true) { _, phase in
            guard phase == .active else { return }
            router.refreshToday()
            reminders.refresh(mayAsk: false)
        }
        .task(id: router.today) {
            let midnight = Calendar.current.date(byAdding: .day, value: 1, to: router.today)!
            while !Task.isCancelled, router.today < midnight {
                try? await Task.sleep(for: .seconds(max(1, midnight.timeIntervalSinceNow)))
                router.refreshToday()
            }
        }
        .tint(Theme.accent)
        .fontDesign(.rounded)
    }

    private func deletePending() {
        guard let task = deleting else { return }
        deleting = nil
        withAnimation { actions.delete(task) }
    }
}

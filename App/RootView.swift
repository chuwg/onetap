import SwiftData
import SwiftUI

struct RootView: View {
    @State private var actions: TaskActions
    @State private var router = Router()
    @State private var deleting: TaskItem?

    init(context: ModelContext) {
        _actions = State(initialValue: TaskActions(context: context))
    }

    var body: some View {
        TabView {
            TodayView().tabItem { Label("오늘", systemImage: "sun.max") }
            UpcomingView().tabItem { Label("예정", systemImage: "calendar") }
            ListsView().tabItem { Label("목록", systemImage: "tray.full") }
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
        .tint(Theme.accent)
        .fontDesign(.rounded)
    }

    private func deletePending() {
        guard let task = deleting else { return }
        deleting = nil
        withAnimation { actions.delete(task) }
    }
}

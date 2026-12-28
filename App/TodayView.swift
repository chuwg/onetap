import SwiftData
import SwiftUI

struct TodayView: View {
    @Query(filter: #Predicate<TaskItem> { $0.completedAt == nil }, sort: \TaskItem.createdAt)
    private var tasks: [TaskItem]

    var body: some View {
        NavigationStack {
            List(tasks) { task in
                Text(task.title)
            }
            .overlay {
                if tasks.isEmpty {
                    ContentUnavailableView("할 일이 없어요", systemImage: "checkmark.circle")
                }
            }
            .navigationTitle("오늘")
        }
    }
}

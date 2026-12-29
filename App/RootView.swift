import SwiftData
import SwiftUI

struct RootView: View {
    @State private var isAdding = false
    @State private var actions: TaskActions

    init(context: ModelContext) {
        _actions = State(initialValue: TaskActions(context: context))
    }

    var body: some View {
        TodayView()
            .safeAreaInset(edge: .bottom) {
                HStack(spacing: 12) {
                    if let notice = actions.notice {
                        NoticeBar(notice: notice)
                            .layoutPriority(1)
                            .transition(.move(edge: .bottom).combined(with: .opacity))
                    }
                    Spacer(minLength: 0)
                    addButton
                }
                .padding(.horizontal, 20)
                .padding(.bottom, 8)
            }
            .sheet(isPresented: $isAdding) { QuickAddView() }
            .environment(actions)
    }

    private var addButton: some View {
        Button("할 일 추가", systemImage: "plus") { isAdding = true }
            .labelStyle(.iconOnly)
            .font(.title2.bold())
            .foregroundStyle(.white)
            .frame(width: 60, height: 60)
            .background(Color.accentColor, in: .circle)
            .shadow(radius: 4, y: 2)
    }
}

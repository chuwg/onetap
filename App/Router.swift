import Observation
import SwiftUI

/// 어느 탭에서든 같은 창을 띄운다. 창은 RootView 한 곳에서만 연다.
@MainActor
@Observable
final class Router {
    struct Adding: Identifiable {
        let id = UUID()
        var fallback = QuickAddParser.Fallback.today
        var list: TaskList?
    }

    enum Tab { case today, upcoming, lists }

    var tab = Tab.today
    /// 예정 화면에서 고른 날. 비어 있으면 오늘을 따라간다.
    var pickedDay: Date?
    var adding: Adding?
    var editing: TaskItem?
    var postponing: TaskItem?
    var isShowingSettings = false
    var hasSheet: Bool { adding != nil || editing != nil || postponing != nil || isShowingSettings }
    /// 추가 창을 닫아도 쓰던 글을 남겨 둔다.
    var unsentText = ""
    /// 앱을 켜 둔 채 자정이 지나도 화면이 전날에 머물지 않게 RootView가 갱신한다.
    private(set) var today = DayClock().day(of: .now)

    func open(_ url: URL) {
        guard let day = DayLink.day(from: url) else { return }
        pickedDay = day == today ? nil : day
        tab = .upcoming
    }

    func closeSheets() {
        adding = nil
        editing = nil
        postponing = nil
        isShowingSettings = false
    }

    func refreshToday(now: Date = .now) {
        let day = DayClock().day(of: now)
        if day != today { today = day }
    }
}

extension View {
    /// 오른쪽 아래 + 버튼과 되돌리기 안내. 지금 보는 날짜나 목록을 넘기면 그쪽으로 추가된다.
    func addBar(_ adding: @escaping () -> Router.Adding = { Router.Adding() }) -> some View {
        modifier(AddBar(adding: adding))
    }
}

private struct AddBar: ViewModifier {
    @Environment(Router.self) private var router
    @Environment(TaskActions.self) private var actions
    let adding: () -> Router.Adding

    func body(content: Content) -> some View {
        content.safeAreaInset(edge: .bottom) {
            HStack(spacing: 12) {
                if let notice = actions.notice {
                    NoticeBar(notice: notice)
                        .layoutPriority(1)
                        .transition(.move(edge: .bottom).combined(with: .opacity))
                }
                Spacer(minLength: 0)
                Button("할 일 추가", systemImage: "plus") { router.adding = adding() }
                    .labelStyle(.iconOnly)
                    .font(.title2.bold())
                    .foregroundStyle(Theme.onAccent)
                    .frame(width: 60, height: 60)
                    .background(Theme.accentFill, in: .circle)
                    .shadow(color: Theme.accentFill.opacity(0.35), radius: 8, y: 4)
            }
            .padding(.horizontal, 20)
            .padding(.bottom, 8)
        }
    }
}

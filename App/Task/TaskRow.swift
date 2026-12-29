import SwiftUI

/// 모든 화면이 같이 쓰는 할 일 한 줄. 체크, 양쪽 밀기, 상세 열기까지 포함한다.
struct TaskRow: View {
    @Environment(TaskActions.self) private var actions
    @Environment(Router.self) private var router

    let task: TaskItem
    var showsDate = false
    var isOverdue = false
    var showsList = true

    private var isDone: Bool { task.completedAt != nil }

    var body: some View {
        HStack(spacing: 4) {
            Button(action: toggle) {
                Image(systemName: isDone ? "checkmark.circle.fill" : "circle")
                    .font(.title2)
                    .foregroundStyle(isDone ? Theme.done : Theme.subInk)
                    .symbolEffect(.bounce, value: isDone)
                    .frame(width: 44, height: 44)
                    .contentShape(.rect)
            }
            .buttonStyle(.plain)
            .accessibilityLabel(isDone ? "\(task.title) 완료 취소" : "\(task.title) 완료")

            Button { router.editing = task } label: { content }
                .buttonStyle(.plain)
                .accessibilityHint("자세히 보기")
                .accessibilityIdentifier("상세 \(task.title)")
        }
        .listRowInsets(EdgeInsets(top: 5, leading: 8, bottom: 5, trailing: 16))
        .listRowBackground(Theme.card)
        .alignmentGuide(.listRowSeparatorLeading) { _ in 48 }
        .swipeActions(edge: .leading) {
            Button(
                isDone ? "완료 취소" : "완료",
                systemImage: isDone ? "arrow.uturn.backward" : "checkmark", action: toggle
            )
            .tint(Theme.done)
        }
        .swipeActions(edge: .trailing) {
            if !isDone {
                if actions.isAfterToday(task) {
                    Button("오늘", systemImage: "sun.max") { withAnimation { actions.moveToToday(task) } }
                        .tint(Theme.accent)
                } else {
                    Button("내일", systemImage: "sunrise") { withAnimation { actions.postponeToTomorrow(task) } }
                        .tint(Theme.accent)
                }
                Button("날짜", systemImage: "calendar") { router.postponing = task }
                    .tint(Theme.saturday)
            }
        }
    }

    private var content: some View {
        HStack(spacing: 6) {
            VStack(alignment: .leading, spacing: 3) {
                HStack(spacing: 4) {
                    if task.isImportant && !isDone {
                        Image(systemName: "exclamationmark")
                            .font(.body.bold())
                            .foregroundStyle(Theme.accent)
                            .accessibilityLabel("중요")
                    }
                    Text(task.title)
                        .strikethrough(isDone)
                        .foregroundStyle(isDone ? Theme.subInk : Theme.ink)
                        .multilineTextAlignment(.leading)
                }
                if !when.isEmpty || visibleList != nil {
                    HStack(spacing: 6) {
                        if !when.isEmpty {
                            Text(when)
                                .font(.subheadline)
                                .foregroundStyle(isOverdue ? Theme.accent : Theme.subInk)
                        }
                        if let list = visibleList {
                            Text(list.name)
                                .font(.caption.weight(.semibold))
                                .foregroundStyle(Theme.color(of: list))
                                .padding(.horizontal, 8)
                                .padding(.vertical, 2)
                                .background(Theme.color(of: list).opacity(0.13), in: .capsule)
                        }
                    }
                }
            }
            Spacer(minLength: 0)
            if !task.note.isEmpty {
                Image(systemName: "note.text").accessibilityLabel("메모 있음")
            }
            if task.repeatRule != nil {
                Image(systemName: "repeat").accessibilityLabel("반복")
            }
        }
        .font(.body)
        .imageScale(.small)
        .foregroundStyle(Theme.subInk)
        .frame(minHeight: 44)
        .contentShape(.rect)
    }

    private var visibleList: TaskList? { showsList ? task.list : nil }

    private var when: String {
        guard let due = task.due else { return "" }
        var parts: [String] = []
        if showsDate { parts.append(due.formatted(.dateTime.month().day().weekday())) }
        if task.hasTime { parts.append(due.formatted(.dateTime.hour().minute())) }
        return parts.joined(separator: " ")
    }

    private func toggle() {
        withAnimation {
            if isDone { actions.reopen(task) } else { actions.complete(task) }
        }
    }
}

/// 화면 맨 아래에 접어 두는 "완료 N개"
struct CompletedSection: View {
    let tasks: [TaskItem]
    var showsList = true
    @State private var isExpanded = false

    var body: some View {
        if !tasks.isEmpty {
            Section {
                DisclosureGroup("완료 \(tasks.count)개", isExpanded: $isExpanded) {
                    ForEach(tasks) { TaskRow(task: $0, showsList: showsList) }
                }
                .foregroundStyle(Theme.subInk)
                .listRowBackground(Theme.card)
            }
        }
    }
}

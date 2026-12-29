import SwiftUI

struct TaskRow: View {
    let task: TaskItem
    var showsDate = false
    let onToggle: () -> Void
    let onOpen: () -> Void

    private var isDone: Bool { task.completedAt != nil }

    var body: some View {
        HStack(spacing: 4) {
            Button(action: onToggle) {
                Image(systemName: isDone ? "checkmark.circle.fill" : "circle")
                    .font(.title2)
                    .foregroundStyle(isDone ? Color.accentColor : .secondary)
                    .frame(width: 44, height: 44)
                    .contentShape(.rect)
            }
            .buttonStyle(.plain)
            .accessibilityLabel(isDone ? "\(task.title) 완료 취소" : "\(task.title) 완료")

            Button(action: onOpen) {
                HStack(spacing: 4) {
                    VStack(alignment: .leading, spacing: 2) {
                        HStack(spacing: 4) {
                            if task.isImportant && !isDone {
                                Image(systemName: "exclamationmark")
                                    .font(.body.bold())
                                    .foregroundStyle(.red)
                                    .accessibilityLabel("중요")
                            }
                            Text(task.title)
                                .strikethrough(isDone)
                                .foregroundStyle(isDone ? .secondary : .primary)
                        }
                        if !details.isEmpty {
                            Text(details)
                                .font(.subheadline)
                                .foregroundStyle(showsDate ? .red : .secondary)
                        }
                    }
                    Spacer(minLength: 0)
                    if !task.note.isEmpty {
                        Image(systemName: "note.text")
                            .font(.footnote)
                            .foregroundStyle(.secondary)
                            .accessibilityLabel("메모 있음")
                    }
                    if task.repeatRule != nil {
                        Image(systemName: "repeat")
                            .font(.footnote)
                            .foregroundStyle(.secondary)
                            .accessibilityLabel("반복")
                    }
                }
                .frame(minHeight: 44)
                .contentShape(.rect)
            }
            .buttonStyle(.plain)
            .accessibilityHint("자세히 보기")
            .accessibilityIdentifier("상세 \(task.title)")
        }
        .listRowInsets(EdgeInsets(top: 4, leading: 8, bottom: 4, trailing: 16))
    }

    private var details: String {
        var parts: [String] = []
        if let due = task.due {
            if showsDate { parts.append(due.formatted(.dateTime.month().day().weekday())) }
            if task.hasTime { parts.append(due.formatted(.dateTime.hour().minute())) }
        }
        if let list = task.list { parts.append(list.name) }
        return parts.joined(separator: " · ")
    }
}

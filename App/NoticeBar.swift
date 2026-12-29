import SwiftUI

struct NoticeBar: View {
    @Environment(TaskActions.self) private var actions
    let notice: TaskActions.Notice

    var body: some View {
        HStack(spacing: 4) {
            Text(notice.message)
                .font(.subheadline)
                .lineLimit(2)
            if notice.undo != nil {
                Button("되돌리기") { withAnimation { actions.undo() } }
                    .font(.subheadline.bold())
                    .fixedSize()
                    .frame(minHeight: 44)
                    .padding(.horizontal, 8)
                    .contentShape(.rect)
            }
        }
        .padding(.leading, 16)
        .padding(.trailing, 8)
        .frame(minHeight: 48)
        .background(.regularMaterial, in: .capsule)
        .shadow(radius: 4, y: 2)
        .task(id: notice.id) {
            AccessibilityNotification.Announcement(notice.message).post()
            try? await Task.sleep(for: .seconds(3))
            guard !Task.isCancelled else { return }
            withAnimation { actions.dismissNotice(notice.id) }
        }
    }
}

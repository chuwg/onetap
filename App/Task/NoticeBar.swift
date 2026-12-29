import SwiftUI

struct NoticeBar: View {
    @Environment(TaskActions.self) private var actions
    let notice: TaskActions.Notice

    var body: some View {
        HStack(spacing: 4) {
            Text(notice.message)
                .font(.subheadline)
                .foregroundStyle(Theme.ink)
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
        .background(Theme.card, in: .capsule)
        .shadow(color: .black.opacity(0.12), radius: 8, y: 3)
    }
}

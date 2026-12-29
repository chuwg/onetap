import SwiftData
import SwiftUI

struct TaskDetailView: View {
    @Environment(\.dismiss) private var dismiss
    @Environment(TaskActions.self) private var actions
    @Environment(Reminders.self) private var reminders
    @Query(sort: \TaskList.order) private var lists: [TaskList]

    let task: TaskItem
    let onDelete: () -> Void
    private let original: TaskDraft
    @State private var draft: TaskDraft

    init(task: TaskItem, onDelete: @escaping () -> Void) {
        self.task = task
        self.onDelete = onDelete
        original = TaskDraft(task)
        _draft = State(initialValue: original)
    }

    var body: some View {
        NavigationStack {
            Form {
                Section {
                    TextField("제목", text: $draft.title)
                        .accessibilityIdentifier("detailTitle")
                    TextField("메모", text: $draft.note, axis: .vertical)
                        .lineLimit(2...8)
                        .accessibilityIdentifier("detailNote")
                }
                .listRowBackground(Theme.card)
                Section {
                    Toggle("날짜", isOn: $draft.hasDay.animation())
                    if draft.hasDay {
                        DatePicker("날짜 고르기", selection: $draft.moment, displayedComponents: .date)
                        Toggle("시간", isOn: $draft.hasTime.animation())
                        if draft.hasTime {
                            DatePicker("시간 고르기", selection: $draft.moment, displayedComponents: .hourAndMinute)
                            if reminders.isDenied {
                                VStack(alignment: .leading, spacing: 4) {
                                    Text("알림이 꺼져 있어 이 시각에 알려 드릴 수 없어요")
                                        .font(.subheadline)
                                        .foregroundStyle(Theme.subInk)
                                    Link("설정에서 알림 켜기", destination: URL(string: UIApplication.openNotificationSettingsURLString)!)
                                        .frame(minHeight: 44)
                                }
                            }
                        }
                        Picker("반복", selection: $draft.repeatRule) {
                            Text("안 함").tag(RepeatRule?.none)
                            ForEach(RepeatRule.allCases, id: \.self) { Text($0.label).tag(RepeatRule?.some($0)) }
                        }
                    }
                }
                .listRowBackground(Theme.card)
                Section {
                    Picker("목록", selection: $draft.list) {
                        Text("없음").tag(TaskList?.none)
                        ForEach(lists) { Text($0.name).tag(TaskList?.some($0)) }
                    }
                    Toggle("중요", isOn: $draft.isImportant)
                }
                .listRowBackground(Theme.card)
                Section {
                    Button("할 일 삭제", role: .destructive) {
                        onDelete()
                        dismiss()
                    }
                    .frame(maxWidth: .infinity)
                }
                .listRowBackground(Theme.card)
            }
            .warmList()
            .navigationTitle("할 일")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("취소") { dismiss() }
                }
                ToolbarItem(placement: .confirmationAction) {
                    Button("저장") {
                        withAnimation { actions.update(task, with: draft) }
                        dismiss()
                    }
                    .disabled(draft.trimmedTitle.isEmpty || draft == original)
                }
            }
        }
        // 고치던 내용이 있으면 실수로 쓸어내려 잃지 않게 한다.
        .interactiveDismissDisabled(draft != original)
    }
}

import SwiftData
import SwiftUI

struct TaskDetailView: View {
    @Environment(\.dismiss) private var dismiss
    @Environment(TaskActions.self) private var actions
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
                Section {
                    Toggle("날짜", isOn: $draft.hasDay.animation())
                    if draft.hasDay {
                        DatePicker("날짜 고르기", selection: $draft.moment, displayedComponents: .date)
                        Toggle("시간", isOn: $draft.hasTime.animation())
                        if draft.hasTime {
                            DatePicker("시간 고르기", selection: $draft.moment, displayedComponents: .hourAndMinute)
                        }
                        Picker("반복", selection: $draft.repeatRule) {
                            Text("안 함").tag(RepeatRule?.none)
                            ForEach(repeatChoices, id: \.self) { Text($0.label).tag(RepeatRule?.some($0)) }
                        }
                    }
                }
                Section {
                    Picker("목록", selection: $draft.list) {
                        Text("없음").tag(TaskList?.none)
                        ForEach(lists) { Text($0.name).tag(TaskList?.some($0)) }
                    }
                    Toggle("중요", isOn: $draft.isImportant)
                }
                Section {
                    Button("할 일 삭제", role: .destructive) {
                        onDelete()
                        dismiss()
                    }
                    .frame(maxWidth: .infinity)
                }
            }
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

    /// 근무 기준 반복은 근무표가 연결되기 전에는 새로 고를 수 없고, 이미 정해진 값만 보여 준다.
    private var repeatChoices: [RepeatRule] {
        [.daily, .weekly] + [original.repeatRule].compactMap { $0 }.filter { $0 == .firstDayOff || $0 == .firstNight }
    }
}

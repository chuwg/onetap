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

    private var repeatOptions: [RepeatRule] {
        var options: [RepeatRule] = [
            .daily, .weekdays, .weekly, .every(days: 14), .monthly(day: dayOfMonth(draft.moment)), .every(days: 3),
        ]
        // 고를 수 있는 것에 없는 값(5일마다, 말일로 온 매월 31일)도 고른 상태로 보여야 한다.
        if let rule = draft.repeatRule, !options.contains(rule) { options[rule.isMonthly ? 4 : 5] = rule }
        return options
    }

    private func dayOfMonth(_ date: Date) -> Int { Calendar.current.component(.day, from: date) }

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
                            Picker("미리 알림", selection: $draft.earlyMinutes) {
                                Text("안 함").tag(Int?.none)
                                ForEach(EarlyReminder.options(including: draft.earlyMinutes), id: \.self) {
                                    Text(EarlyReminder.label($0)).tag(Int?.some($0))
                                }
                            }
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
                            ForEach(repeatOptions, id: \.self) { Text($0.label).tag(RepeatRule?.some($0)) }
                        }
                        if case .every(let days) = draft.repeatRule {
                            Stepper("\(days)일 간격", value: Binding { days } set: { draft.repeatRule = .every(days: $0) }, in: 2...90)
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
            .onChange(of: draft.moment) { _, moment in
                if case .monthly = draft.repeatRule { draft.repeatRule = .monthly(day: dayOfMonth(moment)) }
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
}

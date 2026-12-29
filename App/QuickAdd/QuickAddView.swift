import SwiftData
import SwiftUI
import WidgetKit

struct QuickAddView: View {
    private enum Editing: String, Identifiable {
        case day, time
        var id: String { rawValue }
    }

    private enum DayChoice {
        case on(Date), someday
    }

    @Environment(\.modelContext) private var context
    @Query(sort: \TaskList.order) private var lists: [TaskList]
    @FocusState private var isFocused: Bool

    @State private var text = ""
    @State private var ignored: Set<QuickAddParser.Kind> = []
    @State private var dayChoice: DayChoice?
    @State private var timeChoice: Date?
    @State private var listChoice: String?
    @State private var editing: Editing?
    @State private var lastAdded: String?
    @State private var skipsDefaultList = false

    let adding: Router.Adding

    private let clock = DayClock()

    private var draft: QuickAddResult {
        var draft = QuickAddParser(clock: clock).parse(text, now: .now, fallback: adding.fallback, ignoring: ignored)
        let calendar = clock.calendar
        if draft.hasTime, let timeChoice, let due = draft.due {
            let time = calendar.dateComponents([.hour, .minute], from: timeChoice)
            draft.due = calendar.date(bySettingHour: time.hour!, minute: time.minute!, second: 0, of: due)
        }
        switch dayChoice {
        case .on(let day):
            if draft.hasTime, let due = draft.due {
                let time = calendar.dateComponents([.hour, .minute], from: due)
                draft.due = calendar.date(bySettingHour: time.hour!, minute: time.minute!, second: 0, of: day)
            } else {
                draft.due = day
            }
        case .someday:
            draft.due = nil
            draft.hasTime = false
        case nil:
            break
        }
        if draft.listName == nil, !skipsDefaultList { draft.listName = adding.list?.name }
        if draft.listName != nil, let listChoice { draft.listName = listChoice }
        return draft
    }

    var body: some View {
        let draft = draft
        VStack(alignment: .leading, spacing: 8) {
            HStack {
                TextField("할 일 적기  예: 내일 7시 픽업게임", text: $text)
                    .font(.title3)
                    .focused($isFocused)
                    .submitLabel(.done)
                    .onSubmit(add)
                    .accessibilityIdentifier("quickAddField")
                Button("추가", systemImage: "arrow.up.circle.fill", action: add)
                    .labelStyle(.iconOnly)
                    .font(.title)
                    .frame(minWidth: 44, minHeight: 44)
                    .disabled(draft.title.isEmpty)
            }
            ScrollView(.horizontal) {
                HStack(spacing: 8) { chips(draft) }
            }
            .scrollIndicators(.hidden)
            Text(hint(draft))
                .font(.footnote)
                .foregroundStyle(Theme.subInk)
                .lineLimit(1)
        }
        .padding(.horizontal)
        .padding(.top, 20)
        .frame(maxHeight: .infinity, alignment: .top)
        .presentationDetents([.height(170)])
        .presentationDragIndicator(.visible)
        .presentationBackground(Theme.card)
        .onAppear { isFocused = true }
        .onChange(of: text) { _, new in
            if new.isEmpty { resetChoices() }
        }
        .sheet(item: $editing, onDismiss: { isFocused = true }) { picker($0) }
    }

    private func hint(_ draft: QuickAddResult) -> String {
        if !text.isEmpty { return draft.title.isEmpty ? "무엇을 할지도 적어 주세요" : "제목: \(draft.title)" }
        return lastAdded.map { "추가했어요: \($0)" } ?? " "
    }

    // MARK: 칩

    @ViewBuilder
    private func chips(_ draft: QuickAddResult) -> some View {
        let today = clock.day(of: .now)
        Menu {
            Button("오늘") { dayChoice = .on(today) }
            Button("내일") { dayChoice = .on(clock.calendar.date(byAdding: .day, value: 1, to: today)!) }
            Button("날짜 고르기…") { editing = .day }
            Button("언젠가") { dayChoice = .someday }
            keepInTitle(.day, draft)
        } label: {
            chip(dayLabel(draft), "calendar")
        }
        if draft.hasTime, let due = draft.due {
            Menu {
                Button("시간 고치기…") { editing = .time }
                keepInTitle(.time, draft)
            } label: {
                chip(due.formatted(.dateTime.hour().minute()), "clock")
            }
        }
        if let name = draft.listName {
            Menu {
                ForEach(lists) { list in
                    Button(list.name) { listChoice = list.name }
                }
                keepInTitle(.list, draft)
                if !draft.recognized.contains(.list) {
                    Button("목록에 넣지 않기") { skipsDefaultList = true }
                }
            } label: {
                chip(lists.contains { $0.name == name } ? name : "\(name) (새 목록)", "tray")
            }
        }
        if draft.isImportant {
            Menu { keepInTitle(.important, draft) } label: { chip("중요", "exclamationmark") }
        }
        if let rule = draft.repeatRule {
            Menu { keepInTitle(.repeating, draft) } label: { chip(rule.label, "repeat") }
        }
    }

    @ViewBuilder
    private func keepInTitle(_ kind: QuickAddParser.Kind, _ draft: QuickAddResult) -> some View {
        if draft.recognized.contains(kind) {
            Button("인식하지 않고 제목에 두기") {
                ignored.insert(kind)
                switch kind {
                case .day: dayChoice = nil
                case .time: timeChoice = nil
                case .list: listChoice = nil
                case .important, .repeating: break
                }
            }
        }
    }

    private func chip(_ title: String, _ symbol: String) -> some View {
        Label(title, systemImage: symbol)
            .font(.subheadline)
            .padding(.horizontal, 12)
            .frame(minHeight: 36)
            .background(Theme.accentSoft, in: .capsule)
            .frame(minHeight: 44)
            .contentShape(.rect)
    }

    private func dayLabel(_ draft: QuickAddResult) -> String {
        guard let due = draft.due else { return "언젠가" }
        let calendar = clock.calendar
        let distance = calendar.dateComponents(
            [.day], from: clock.day(of: .now), to: calendar.startOfDay(for: due)
        ).day!
        switch distance {
        case 0: return "오늘"
        case 1: return "내일"
        case 2: return "모레"
        default: return due.formatted(.dateTime.month().day().weekday())
        }
    }

    private func picker(_ editing: Editing) -> some View {
        NavigationStack {
            Group {
                switch editing {
                case .day:
                    DatePicker("날짜", selection: Binding(
                        get: { draft.due ?? clock.day(of: .now) },
                        set: { dayChoice = .on(clock.calendar.startOfDay(for: $0)) }
                    ), displayedComponents: .date)
                    .datePickerStyle(.graphical)
                case .time:
                    DatePicker("시간", selection: Binding(
                        get: { draft.due ?? .now },
                        set: { timeChoice = $0 }
                    ), displayedComponents: .hourAndMinute)
                    .datePickerStyle(.wheel)
                    .labelsHidden()
                }
            }
            .padding(.horizontal)
            .toolbar {
                Button("완료") { self.editing = nil }
            }
        }
        .presentationDetents([editing == .day ? .large : .medium])
    }

    // MARK: 저장

    private func add() {
        defer { isFocused = true }
        let draft = draft
        guard !draft.title.isEmpty else { return }
        let task = TaskItem(
            title: draft.title, due: draft.due, hasTime: draft.hasTime, isImportant: draft.isImportant,
            list: draft.listName.map(findOrCreateList), repeatRule: draft.repeatRule
        )
        context.insert(task)
        do {
            try context.save()
        } catch {
            context.rollback()
            lastAdded = nil
            return
        }
        lastAdded = "\(draft.title) · \(dayLabel(draft))"
        text = ""
        resetChoices()
        WidgetCenter.shared.reloadAllTimelines()
    }

    private func findOrCreateList(_ name: String) -> TaskList {
        if let list = lists.first(where: { $0.name == name }) { return list }
        let list = TaskList.next(name, after: lists)
        context.insert(list)
        return list
    }

    private func resetChoices() {
        ignored = []
        dayChoice = nil
        timeChoice = nil
        listChoice = nil
        skipsDefaultList = false
    }
}

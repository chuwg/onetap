import SwiftData
import SwiftUI
import WidgetKit

struct TodayEntry: TimelineEntry {
    struct Row: Identifiable {
        let id: String
        let title: String
        var detail: String?
        var isOverdue = false
        var isImportant = false
    }

    let date: Date
    var rows: [Row] = []
    var hasCompleted = false

    static let example = TodayEntry(date: .now, rows: [
        Row(id: "1", title: "병원 전화", detail: "10:00"),
        Row(id: "2", title: "장보기"),
        Row(id: "3", title: "택배 보내기", isImportant: true),
        Row(id: "4", title: "산책 30분"),
    ])
}

struct TodayProvider: TimelineProvider {
    func placeholder(in context: Context) -> TodayEntry { .example }

    func getSnapshot(in context: Context, completion: @escaping (TodayEntry) -> Void) {
        let entry = load(at: [.now]).first
        completion(context.isPreview && entry?.rows.isEmpty != false ? .example : entry ?? TodayEntry(date: .now))
    }

    func getTimeline(in context: Context, completion: @escaping (Timeline<TodayEntry>) -> Void) {
        // 앱을 열지 않아도 자정에 새 날의 할 일로 바뀐다.
        let midnight = Calendar.current.date(byAdding: .day, value: 1, to: DayClock().day(of: .now))!
        completion(Timeline(entries: load(at: [.now, midnight]), policy: .after(midnight)))
    }

    private func load(at dates: [Date]) -> [TodayEntry] {
        guard let container = try? Store.makeContainer(),
              let tasks = try? ModelContext(container).fetch(FetchDescriptor<TaskItem>())
        else { return dates.map { TodayEntry(date: $0) } }
        return dates.map { date in
            let today = TodayList(tasks: tasks, now: date)
            let rows = today.overdue.map { row($0, isOverdue: true) } + (today.timed + today.untimed).map { row($0) }
            return TodayEntry(date: date, rows: rows, hasCompleted: !today.completed.isEmpty)
        }
    }

    private func row(_ task: TaskItem, isOverdue: Bool = false) -> TodayEntry.Row {
        let detail = isOverdue
            ? task.due?.formatted(.dateTime.month(.defaultDigits).day())
            : task.hasTime ? task.due?.formatted(.dateTime.hour().minute()) : nil
        return TodayEntry.Row(
            id: task.token, title: task.title, detail: detail, isOverdue: isOverdue, isImportant: task.isImportant
        )
    }
}

struct TodayWidgetView: View {
    @Environment(\.widgetFamily) private var family
    let entry: TodayEntry

    var body: some View {
        Group {
            switch family {
            case .accessoryRectangular: lockScreen
            case .systemMedium: medium
            case .systemLarge: column(limit: 9)
            default: column(limit: 3)
            }
        }
        // 위젯은 크기가 정해져 있어 글씨를 끝까지 키우면 할 일이 잘린다.
        .dynamicTypeSize(...DynamicTypeSize.xLarge)
        .fontDesign(.rounded)
    }

    private func column(limit: Int) -> some View {
        VStack(alignment: .leading, spacing: 4) {
            HStack {
                Text(family == .systemSmall ? "오늘" : entry.date.formatted(.dateTime.month().day().weekday(.wide)))
                    .foregroundStyle(Theme.ink)
                Spacer()
                if !entry.rows.isEmpty { Text("\(entry.rows.count)").foregroundStyle(Theme.accent) }
            }
            .font(.headline)
            if entry.rows.isEmpty { empty } else { rows(limit: limit) }
        }
    }

    private var medium: some View {
        HStack(spacing: 14) {
            VStack(alignment: .leading, spacing: 0) {
                Text(entry.date.formatted(.dateTime.weekday(.wide)))
                    .font(.caption.bold())
                    .foregroundStyle(Theme.accent)
                Text(entry.date.formatted(.dateTime.day()).filter(\.isNumber))
                    .font(.largeTitle.bold())
                    .foregroundStyle(Theme.ink)
                Spacer()
                if !entry.rows.isEmpty {
                    Text("\(entry.rows.count)개 남음").font(.caption).foregroundStyle(Theme.subInk)
                }
            }
            .frame(width: 62, alignment: .leading)
            if entry.rows.isEmpty { empty } else { rows(limit: 4) }
        }
    }

    private func rows(limit: Int) -> some View {
        VStack(alignment: .leading, spacing: 0) {
            ForEach(entry.rows.prefix(limit)) { row in
                HStack(spacing: 0) {
                    Button(intent: CompleteTaskIntent(token: row.id)) {
                        Image(systemName: "circle")
                            .font(.title3)
                            .foregroundStyle(row.isOverdue ? Theme.accent : Theme.subInk)
                            .frame(width: 30, height: 30, alignment: .leading)
                            .contentShape(.rect)
                    }
                    .buttonStyle(.plain)
                    .accessibilityLabel("\(row.title) 완료")
                    if row.isImportant { Text("! ").bold().foregroundStyle(Theme.accent) }
                    Text(row.title).foregroundStyle(Theme.ink)
                    Spacer(minLength: 4)
                    if family != .systemSmall, let detail = row.detail {
                        Text(detail)
                            .font(.caption)
                            .foregroundStyle(row.isOverdue ? Theme.accent : Theme.subInk)
                            .layoutPriority(1)
                    }
                }
                .font(.subheadline)
                .lineLimit(1)
            }
            Spacer(minLength: 0)
        }
    }

    private var empty: some View {
        Text(emptyMessage)
            .font(.subheadline)
            .foregroundStyle(Theme.subInk)
            .frame(maxWidth: .infinity, maxHeight: .infinity)
            .multilineTextAlignment(.center)
    }

    private var emptyMessage: String {
        entry.hasCompleted ? "오늘 할 일을\n다 끝냈어요" : "오늘은\n할 일이 없어요"
    }

    private var lockScreen: some View {
        VStack(alignment: .leading, spacing: 2) {
            if entry.rows.isEmpty {
                Text(emptyMessage)
                    .multilineTextAlignment(.center)
                    .frame(maxWidth: .infinity)
            }
            ForEach(entry.rows.prefix(3)) { row in
                HStack(spacing: 4) {
                    Image(systemName: "circle").font(.caption2.bold())
                    Text(row.isImportant ? "! \(row.title)" : row.title).lineLimit(1)
                    Spacer(minLength: 4)
                    if let detail = row.detail {
                        Text(detail).font(.caption2.weight(.semibold)).fixedSize()
                    }
                }
            }
        }
        .font(.footnote.weight(.semibold))
        .padding(.horizontal, 8)
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        // 밝은 배경 사진 위에서는 카드가 진할수록 흰 글자가 묻힌다.
        .background { AccessoryWidgetBackground().opacity(0.6).clipShape(.rect(cornerRadius: 14)) }
    }
}

@main
struct TodayWidget: Widget {
    var body: some WidgetConfiguration {
        // kind를 바꾸면 이미 홈 화면에 올려 둔 위젯이 사라진다.
        StaticConfiguration(kind: "remaining", provider: TodayProvider()) { entry in
            TodayWidgetView(entry: entry).containerBackground(Theme.background, for: .widget)
        }
        .configurationDisplayName("오늘 할 일")
        .description("오늘 할 일을 보고 바로 체크합니다.")
        .supportedFamilies([.systemSmall, .systemMedium, .systemLarge, .accessoryRectangular])
    }
}

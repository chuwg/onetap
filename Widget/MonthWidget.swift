import EventKit
import SwiftData
import SwiftUI
import WidgetKit

@main
struct OnetapWidgets: WidgetBundle {
    var body: some Widget {
        TodayWidget()
        MonthWidget()
    }
}

struct MonthEntry: TimelineEntry {
    struct Item {
        let title: String
        /// 일정은 캘린더 색이 있고, 할 일은 없다.
        var color: Color?
        var isOverdue = false
    }

    let date: Date
    var items: [Date: [Item]] = [:]
    /// 오늘 할 일 위젯의 개수와 같다. 지난 할 일도 센다.
    var remaining = 0

    static var example: MonthEntry {
        let calendar = Calendar.current
        let today = calendar.startOfDay(for: .now)
        let samples = [
            (-6, Item(title: "가족 저녁", color: Theme.saturday)), (-2, Item(title: "장보기")), (0, Item(title: "병원 전화")),
            (0, Item(title: "생일", color: Theme.accentFill)), (3, Item(title: "픽업게임")), (5, Item(title: "여행", color: Theme.done)),
            (6, Item(title: "여행", color: Theme.done)), (9, Item(title: "관리비")),
        ]
        return MonthEntry(date: .now, items: Dictionary(grouping: samples) {
            calendar.date(byAdding: .day, value: $0.0, to: today)!
        }.mapValues { $0.map(\.1) }, remaining: 1)
    }
}

struct MonthProvider: TimelineProvider {
    func placeholder(in context: Context) -> MonthEntry { .example }

    func getSnapshot(in context: Context, completion: @escaping (MonthEntry) -> Void) {
        let entry = load(at: [.now])[0]
        completion(context.isPreview && entry.items.isEmpty ? .example : entry)
    }

    func getTimeline(in context: Context, completion: @escaping (Timeline<MonthEntry>) -> Void) {
        let midnight = Calendar.current.date(byAdding: .day, value: 1, to: DayClock().day(of: .now))!
        // 다른 앱이 캘린더를 바꿔도 위젯에는 알려 주지 않아 한 시간마다 다시 읽는다.
        completion(Timeline(entries: load(at: [.now, midnight]), policy: .after(min(midnight, .now + 3600))))
    }

    private func load(at dates: [Date]) -> [MonthEntry] {
        let calendar = Calendar.current
        let store = EKEventStore()
        let container = try? Store.makeContainer()
        let tasks = container.flatMap { try? ModelContext($0).fetch(FetchDescriptor<TaskItem>()) } ?? []
        return dates.map { date in
            let days = calendar.monthWeeks(of: date).flatMap { $0 }
            let end = calendar.date(byAdding: .day, value: 1, to: days.last!)!
            let events = CalendarReader.events(in: store, from: days[0], to: end)
            let today = calendar.startOfDay(for: date)
            var items: [Date: [MonthEntry.Item]] = [:]
            for day in days {
                let found = events.filter { CalendarReader.covers($0, day) }.map {
                    MonthEntry.Item(title: $0.title ?? "제목 없음", color: Color(cgColor: $0.calendar.cgColor))
                } + DayTasks(tasks: tasks, day: day, clock: DayClock()).open.map {
                    MonthEntry.Item(title: $0.title, isOverdue: day < today)
                }
                if !found.isEmpty { items[day] = found }
            }
            let list = TodayList(tasks: tasks, now: date)
            return MonthEntry(
                date: date, items: items, remaining: list.overdue.count + list.timed.count + list.untimed.count
            )
        }
    }
}

struct MonthWidgetView: View {
    @Environment(\.widgetRenderingMode) private var renderingMode
    @Environment(\.self) private var environment
    let entry: MonthEntry

    private let calendar = Calendar.current
    private static let gap: CGFloat = 3, numberHeight: CGFloat = 17, lineHeight: CGFloat = 11, lineGap: CGFloat = 0.7
    /// 홈 화면을 한 가지 색으로 물들이면 칠한 면 위의 글자가 묻힌다.
    private var isFullColor: Bool { renderingMode == .fullColor }

    var body: some View {
        let weeks = calendar.monthWeeks(of: entry.date)
        VStack(spacing: 4) {
            header
            HStack(spacing: Self.gap) {
                ForEach(weeks[0], id: \.self) { day in
                    Text(day.formatted(.dateTime.weekday(.narrow)))
                        .font(.system(size: 10, weight: .semibold))
                        .foregroundStyle(Theme.color(ofWeekday: day, normal: Theme.subInk))
                        .frame(maxWidth: .infinity)
                }
            }
            .accessibilityHidden(true)
            GeometryReader { area in
                let height = (area.size.height - Self.gap * CGFloat(weeks.count - 1)) / CGFloat(weeks.count)
                let lines = max(1, Int((height - 2 - Self.numberHeight) / (Self.lineHeight + Self.lineGap)))
                VStack(spacing: Self.gap) {
                    ForEach(weeks, id: \.first) { week in
                        HStack(spacing: Self.gap) {
                            ForEach(week, id: \.self) { day in
                                Link(destination: DayLink.url(for: day)) { cell(day, lines: lines) }
                            }
                        }
                        .frame(height: height)
                    }
                }
            }
        }
        .padding(11)
        .fontDesign(.rounded)
    }

    private var header: some View {
        HStack(alignment: .firstTextBaseline, spacing: 5) {
            Text(entry.date.formatted(.dateTime.month(.wide)))
                .font(.system(size: 19, weight: .bold))
                .foregroundStyle(Theme.accent)
            Text(entry.date.formatted(.dateTime.year()))
                .font(.system(size: 12, weight: .semibold))
                .foregroundStyle(Theme.subInk)
            Spacer()
            if entry.remaining > 0 {
                Text("오늘 \(entry.remaining)개")
                    .font(.system(size: 11, weight: .semibold))
                    .foregroundStyle(Theme.accent)
                    .padding(.horizontal, 8)
                    .padding(.vertical, 2)
                    .background(soft, in: .capsule)
            }
        }
        .padding(.horizontal, 4)
    }

    private var soft: Color { isFullColor ? Theme.accentSoft : Theme.ink.opacity(0.2) }

    private func cell(_ day: Date, lines: Int) -> some View {
        let items = entry.items[day] ?? []
        let isToday = calendar.isDate(day, inSameDayAs: entry.date)
        return VStack(spacing: Self.lineGap) {
            Text("\(calendar.component(.day, from: day))")
                .font(.system(size: 11, weight: isToday ? .bold : .medium))
                .foregroundStyle(isToday && isFullColor ? Theme.onAccent : Theme.color(ofWeekday: day, normal: Theme.ink))
                .frame(width: 16, height: 16)
                .background { if isToday, isFullColor { Circle().fill(Theme.accentFill) } }
                .frame(maxWidth: .infinity)
                .overlay(alignment: .trailing) {
                    if items.count > lines {
                        Text("+\(items.count - lines)").font(.system(size: 8, weight: .semibold)).foregroundStyle(Theme.subInk)
                    }
                }
                .frame(height: Self.numberHeight - Self.lineGap)
            ForEach(Array(items.prefix(lines).enumerated()), id: \.offset) { _, item in line(item) }
            Spacer(minLength: 0)
        }
        .padding(.top, 1)
        .padding(.horizontal, 2)
        .background(isToday ? soft : isFullColor ? Theme.card : Theme.ink.opacity(0.08), in: .rect(cornerRadius: 7))
        .opacity(calendar.isDate(day, equalTo: entry.date, toGranularity: .month) ? 1 : 0.4)
        .contentShape(.rect)
        .accessibilityElement(children: .ignore)
        .accessibilityLabel(([day.formatted(.dateTime.month().day().weekday(.wide))] + items.map(\.title)).joined(separator: ", "))
    }

    /// 칸이 좁아 말줄임표 대신 칸 끝에서 자른다.
    private func line(_ item: MonthEntry.Item) -> some View {
        HStack(spacing: 2) {
            if item.color == nil {
                Circle().strokeBorder(Theme.accent, lineWidth: 1).frame(width: 5, height: 5)
            }
            Text(item.title)
                .font(.system(size: 9, weight: .medium))
                .foregroundStyle(item.color.map(textColor) ?? (item.isOverdue ? Theme.accent : Theme.ink))
                .lineLimit(1)
                .fixedSize()
        }
        .padding(.horizontal, 2)
        .frame(minWidth: 0, maxWidth: .infinity, alignment: .leading)
        .frame(height: Self.lineHeight)
        .background(item.color?.opacity(isFullColor ? 1 : 0.25) ?? .clear)
        .clipShape(.rect(cornerRadius: 3))
    }

    /// 캘린더 색은 사용자가 정하므로 노랑처럼 밝은 색 위에서는 어두운 글자를 쓴다.
    private func textColor(on color: Color) -> Color {
        guard isFullColor else { return Theme.ink }
        let c = color.resolve(in: environment)
        let luminance = 0.2126 * c.linearRed + 0.7152 * c.linearGreen + 0.0722 * c.linearBlue
        return luminance > 0.4 ? .black.opacity(0.8) : .white
    }
}

struct MonthWidget: Widget {
    var body: some WidgetConfiguration {
        StaticConfiguration(kind: "month", provider: MonthProvider()) { entry in
            MonthWidgetView(entry: entry).containerBackground(Theme.background, for: .widget)
        }
        .configurationDisplayName("이번 달")
        .description("한 달의 일정과 할 일을 봅니다. 날짜를 누르면 그날이 열립니다.")
        .supportedFamilies([.systemLarge])
        .contentMarginsDisabled()
    }
}

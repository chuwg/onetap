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
    var badges: [Date: Item] = [:]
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
            var badges: [Date: MonthEntry.Item] = [:]
            let badge = CalendarReader.badge
            for day in days {
                let onDay = events.filter { CalendarReader.covers($0, day) }
                let badged = onDay.filter { $0.calendar.calendarIdentifier == badge }
                // 자정을 넘긴 일정은 시작한 날에만 보인다. 며칠짜리 종일 일정은 날마다 보인다.
                badges[day] = (badged.first { $0.startDate >= day } ?? badged.first(where: \.isAllDay)).map(item)
                let found = onDay.filter { $0.calendar.calendarIdentifier != badge }.map(item) + DayTasks(tasks: tasks, day: day, clock: DayClock()).open.map {
                    MonthEntry.Item(title: $0.title, isOverdue: day < today)
                }
                if !found.isEmpty { items[day] = found }
            }
            let list = TodayList(tasks: tasks, now: date)
            return MonthEntry(
                date: date, items: items, badges: badges, remaining: list.overdue.count + list.timed.count + list.untimed.count
            )
        }
    }

    private func item(_ event: EKEvent) -> MonthEntry.Item {
        MonthEntry.Item(title: event.title ?? "제목 없음", color: Color(cgColor: event.calendar.cgColor))
    }
}

struct MonthWidgetView: View {
    @Environment(\.widgetRenderingMode) private var renderingMode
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
        let badge = entry.badges[day]
        let isToday = calendar.isDate(day, inSameDayAs: entry.date)
        let fill = isToday ? soft : isFullColor ? Theme.card : Theme.ink.opacity(0.08)
        return VStack(spacing: Self.lineGap) {
            HStack(spacing: 0) {
                Text("\(calendar.component(.day, from: day))")
                    .font(.system(size: 11, weight: isToday ? .bold : .medium))
                    .foregroundStyle(isToday && isFullColor ? Theme.onAccent : Theme.color(ofWeekday: day, normal: Theme.ink))
                    .frame(width: 16, height: 16)
                    .background { if isToday, isFullColor { Circle().fill(Theme.accentFill) } }
                Spacer(minLength: 0)
                if let badge { badgeLabel(badge) }
            }
            .padding(.horizontal, -1)
            .frame(height: Self.numberHeight - Self.lineGap)
            ForEach(Array(items.prefix(lines).enumerated()), id: \.offset) { index, item in
                HStack(spacing: 1) {
                    line(item)
                    if index == lines - 1, items.count > lines {
                        Text("+\(items.count - lines)")
                            .font(.system(size: 8, weight: .semibold))
                            .foregroundStyle(Theme.subInk)
                            .fixedSize()
                    }
                }
            }
            Spacer(minLength: 0)
        }
        .padding(.top, 1)
        .padding(.horizontal, 2)
        .background(fill, in: .rect(cornerRadius: 7))
        .opacity(calendar.isDate(day, equalTo: entry.date, toGranularity: .month) ? 1 : 0.4)
        .contentShape(.rect)
        .accessibilityElement(children: .ignore)
        .accessibilityLabel(
            ([day.formatted(.dateTime.month().day().weekday(.wide)), badge?.title].compactMap { $0 } + items.map(\.title))
                .joined(separator: ", ")
        )
    }

    /// 글자가 작아 색만으로는 구별이 안 된다. 쉬는 날은 바탕 없이, 야간은 진한 바탕으로 모양을 다르게 한다.
    private func badgeLabel(_ badge: MonthEntry.Item) -> some View {
        let isOff = badge.title.hasPrefix("휴"), isNight = badge.title.hasPrefix("야") && isFullColor
        let color = badge.color ?? Theme.subInk
        return Text(badge.title.prefix(2))
            .font(.system(size: 9.5, weight: .bold))
            .foregroundStyle(isOff ? Theme.subInk : isNight ? .white : Theme.ink)
            .fixedSize()
            .padding(.horizontal, 2)
            .frame(height: 13)
            .background {
                if !isOff {
                    RoundedRectangle(cornerRadius: 4)
                        .fill(color.opacity(isNight ? 1 : 0.25))
                        // 밝은 캘린더 색 위에서도 흰 글자가 읽히게 한다.
                        .overlay { if isNight { RoundedRectangle(cornerRadius: 4).fill(.black.opacity(0.3)) } }
                }
            }
    }

    /// 칸이 좁아 말줄임표 대신 칸 끝에서 자른다.
    private func line(_ item: MonthEntry.Item) -> some View {
        HStack(spacing: 2) {
            if let color = item.color {
                Capsule().fill(color).frame(width: 2.5, height: 9)
            } else {
                Circle().strokeBorder(Theme.accent, lineWidth: 1).frame(width: 5, height: 5)
            }
            Text(item.title)
                .font(.system(size: 9, weight: .medium))
                .foregroundStyle(item.isOverdue ? Theme.accent : Theme.ink)
                .lineLimit(1)
                .fixedSize()
        }
        .padding(.horizontal, item.color == nil ? 2 : 1)
        .frame(minWidth: 0, maxWidth: .infinity, alignment: .leading)
        .frame(height: Self.lineHeight)
        .background(item.color?.opacity(0.2) ?? .clear)
        .clipShape(.rect(cornerRadius: 3))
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

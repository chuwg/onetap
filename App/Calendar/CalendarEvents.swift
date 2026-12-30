import EventKit
import Observation
import SwiftUI
import WidgetKit

/// 아이폰 캘린더의 일정. 읽기만 하고 아무것도 바꾸지 않는다.
@MainActor
@Observable
final class CalendarEvents {
    struct Event: Identifiable {
        let id: String
        let title: String
        let time: String
        let color: Color
    }

    struct Source: Identifiable {
        let id: String
        let title: String
        let color: Color
    }

    private(set) var isOn: Bool
    private(set) var isDenied = false
    private(set) var sources: [Source] = []
    private(set) var badge = CalendarReader.badge
    private var hidden: Set<String>
    private var byDay: [Date: [Event]] = [:]

    private let store = EKEventStore()
    private let samples: ((Date) -> [Event])?

    /// samples를 주면 캘린더를 건드리지 않고 그것만 보여 준다.
    init(samples: ((Date) -> [Event])? = nil) {
        self.samples = samples
        if samples == nil { CalendarReader.adoptOldSettings() }
        isOn = samples != nil || CalendarReader.isOn
        hidden = CalendarReader.hidden
        guard samples == nil else { return }
        NotificationCenter.default.addObserver(forName: .EKEventStoreChanged, object: store, queue: .main) { [weak self] _ in
            MainActor.assumeIsolated { self?.reload() }
        }
        reload()
    }

    func events(on day: Date) -> [Event] {
        guard isOn else { return [] }
        if let samples { return samples(day) }
        return byDay[day] ?? []
    }

    /// 화면에 그 날이 나타날 때 읽어 둔다.
    func load(_ day: Date) {
        guard samples == nil, isOn, byDay[day] == nil else { return }
        byDay[day] = read(day)
    }

    func turnOn() async {
        let isGranted = (try? await store.requestFullAccessToEvents()) ?? false
        isDenied = !isGranted
        setOn(isGranted)
    }

    func turnOff() { setOn(false) }

    func isShown(_ source: Source) -> Bool { !hidden.contains(source.id) }

    func show(_ source: Source, _ isShown: Bool) {
        if isShown { hidden.remove(source.id) } else { hidden.insert(source.id) }
        CalendarReader.hidden = hidden
        reload()
    }

    func showAsBadge(_ id: String?) {
        badge = id
        CalendarReader.badge = id
        reload()
    }

    func reload() {
        guard samples == nil else { return }
        defer { WidgetCenter.shared.reloadTimelines(ofKind: "month") }
        let status = EKEventStore.authorizationStatus(for: .event)
        if status != .notDetermined { isDenied = status != .fullAccess }
        guard isOn, status == .fullAccess else {
            byDay = [:]
            sources = []
            return
        }
        sources = store.calendars(for: .event).map {
            Source(id: $0.calendarIdentifier, title: $0.title, color: Color(cgColor: $0.cgColor))
        }.sorted { $0.title.localizedCompare($1.title) == .orderedAscending }
        for day in byDay.keys { byDay[day] = read(day) }
    }

    private func setOn(_ isOn: Bool) {
        self.isOn = isOn
        CalendarReader.isOn = isOn
        byDay = [:]
        reload()
    }

    private func read(_ day: Date) -> [Event] {
        let end = Calendar.current.date(byAdding: .day, value: 1, to: day)!
        return CalendarReader.events(in: store, from: day, to: end)
            .map { event in
                Event(
                    id: "\(event.eventIdentifier ?? event.title ?? "")@\(event.startDate.timeIntervalSince1970)",
                    title: event.title ?? "제목 없음", time: Self.time(of: event, from: day, to: end),
                    color: Color(cgColor: event.calendar.cgColor)
                )
            }
    }

    private static func time(of event: EKEvent, from day: Date, to end: Date) -> String {
        let clock = { (date: Date) in date.formatted(.dateTime.hour().minute()) }
        let startsBefore = event.startDate < day, endsAfter = event.endDate > end
        if event.isAllDay || (startsBefore && endsAfter) { return "하루 종일" }
        if startsBefore { return "~ \(clock(event.endDate))" }
        if endsAfter || event.startDate == event.endDate { return clock(event.startDate) }
        return "\(clock(event.startDate)) ~ \(clock(event.endDate))"
    }
}

/// 보는 날이 바뀌거나 캘린더를 켜면 다시 읽게 하는 열쇠
struct CalendarDay: Hashable {
    let day: Date
    let isOn: Bool
}

struct EventRow: View {
    let event: CalendarEvents.Event

    var body: some View {
        HStack(spacing: 12) {
            Capsule().fill(event.color).frame(width: 4)
            VStack(alignment: .leading, spacing: 2) {
                Text(event.title).foregroundStyle(Theme.ink)
                Text(event.time).font(.subheadline).foregroundStyle(Theme.subInk)
            }
        }
        .padding(.vertical, 4)
        .accessibilityElement(children: .combine)
        .listRowBackground(Theme.card)
    }
}

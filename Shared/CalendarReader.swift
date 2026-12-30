import EventKit

/// 앱과 위젯이 같은 캘린더를 같은 기준으로 읽게 한다.
enum CalendarReader {
    private static let onKey = "showsCalendar", hiddenKey = "hiddenCalendars", badgeKey = "badgeCalendar"
    private static var shared: UserDefaults { UserDefaults(suiteName: Store.appGroup) ?? .standard }

    static var isOn: Bool {
        get { shared.bool(forKey: onKey) }
        set { shared.set(newValue, forKey: onKey) }
    }

    static var hidden: Set<String> {
        get { Set(shared.stringArray(forKey: hiddenKey) ?? []) }
        set { shared.set(Array(newValue), forKey: hiddenKey) }
    }

    /// 월간 위젯에서 칸을 차지하지 않고 날짜 옆에 작게 보여 줄 캘린더
    static var badge: String? {
        get { shared.string(forKey: badgeKey) }
        set { shared.set(newValue, forKey: badgeKey) }
    }

    /// 전에는 앱만 읽는 곳에 저장했다. 이미 고른 설정을 위젯도 보는 곳으로 옮긴다.
    static func adoptOldSettings() {
        for key in [onKey, hiddenKey] where shared.object(forKey: key) == nil {
            if let old = UserDefaults.standard.object(forKey: key) { shared.set(old, forKey: key) }
        }
    }

    /// 종일 일정이 먼저, 그다음은 시작 시각 순
    static func events(in store: EKEventStore, from start: Date, to end: Date) -> [EKEvent] {
        guard isOn, EKEventStore.authorizationStatus(for: .event) == .fullAccess else { return [] }
        let hidden = hidden
        let calendars = store.calendars(for: .event).filter { !hidden.contains($0.calendarIdentifier) }
        // 빈 배열을 넘기면 "없음"이 아니라 "전부"로 읽힌다.
        guard !calendars.isEmpty else { return [] }
        return store.events(matching: store.predicateForEvents(withStart: start, end: end, calendars: calendars))
            .filter { covers($0, start) || $0.startDate >= start }
            .sorted { ($0.isAllDay ? 0 : 1, $0.startDate) < ($1.isAllDay ? 0 : 1, $1.startDate) }
    }

    /// 전날 자정에 끝난 일정은 그날 것이 아니다.
    static func covers(_ event: EKEvent, _ day: Date) -> Bool {
        let end = Calendar.current.date(byAdding: .day, value: 1, to: day)!
        return event.startDate < end && (event.endDate > day || event.startDate >= day)
    }
}

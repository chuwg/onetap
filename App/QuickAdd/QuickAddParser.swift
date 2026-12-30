import Foundation

struct QuickAddResult {
    var title = ""
    var due: Date?
    var hasTime = false
    var listName: String?
    var isImportant = false
    var repeatRule: RepeatRule?
    var earlyMinutes: Int?
    var recognized: Set<QuickAddParser.Kind> = []
}

/// 한 줄 입력에서 날짜·시간·목록·중요·반복을 떼어 내고 나머지를 제목으로 남긴다.
struct QuickAddParser {
    enum Kind: Hashable { case day, time, list, important, repeating, early }

    /// 날짜를 적지 않았을 때 넣을 곳
    enum Fallback { case today, day(Date), someday }

    var clock = DayClock()

    private var calendar: Calendar { clock.calendar }

    func parse(
        _ input: String, now: Date, fallback: Fallback = .today, ignoring ignored: Set<Kind> = []
    ) -> QuickAddResult {
        let result = parseOnce(input, now: now, fallback: fallback, ignoring: ignored)
        // 시각이 없으면 미리 알릴 수 없으니 적은 말을 버리지 않고 제목에 둔다.
        guard result.earlyMinutes != nil, !result.hasTime else { return result }
        return parseOnce(input, now: now, fallback: fallback, ignoring: ignored.union([.early]))
    }

    private func parseOnce(
        _ input: String, now: Date, fallback: Fallback, ignoring ignored: Set<Kind>
    ) -> QuickAddResult {
        var text = Scanner(input.precomposedStringWithCanonicalMapping)
        var result = QuickAddResult()
        let today = clock.day(of: now)

        if !ignored.contains(.list), let match = text.take(#"#([^\s#]+)"#, particles: false) {
            result.listName = match[1]
            result.recognized.insert(.list)
        }
        if !ignored.contains(.important), text.take("[!！]+", particles: false) != nil || text.takeLeadingMark() {
            result.isImportant = true
            result.recognized.insert(.important)
        }

        // "2일 전 알림"의 "2일"을 날짜로 읽기 전에 먼저 떼어 낸다.
        if !ignored.contains(.early), let minutes = takeEarly(&text) {
            result.earlyMinutes = minutes
            result.recognized.insert(.early)
        }

        var day: Date?
        var isDayImplied = true
        if !ignored.contains(.repeating), let (rule, start) = takeRepeat(&text, today: today) {
            result.repeatRule = rule
            result.recognized.insert(.repeating)
            day = start
            isDayImplied = start == nil
        }

        if !ignored.contains(.time), let moment = takeRelativeTime(&text, now: now) {
            result.due = moment
            result.hasTime = true
            result.recognized.insert(.time)
            result.title = text.remaining
            return result
        }
        let time = ignored.contains(.time) ? nil : takeTime(&text)

        if !ignored.contains(.day), day == nil {
            if text.take("언젠가") != nil {
                result.recognized.insert(.day)
                if time == nil {
                    result.title = text.remaining
                    return result
                }
            } else if let found = takeDay(&text, today: today) {
                day = found.date
                isDayImplied = found.isToday
                result.recognized.insert(.day)
            }
        }

        let hasExplicitDay = result.recognized.contains(.day)
        if day == nil {
            switch fallback {
            case .day(let chosen) where chosen != today:
                day = chosen
                isDayImplied = false
            case .someday where time == nil && result.repeatRule == nil:
                result.title = text.remaining
                return result
            default:
                break
            }
        }
        if let time {
            result.due = resolve(time, on: day ?? today, now: now, canMove: isDayImplied, hasExplicitDay: hasExplicitDay)
            result.hasTime = true
            result.recognized.insert(.time)
        } else {
            result.due = day ?? today
        }
        if let due = result.due, result.repeatRule == .weekdays {
            result.due = skippingWeekend(due)
        }
        result.title = text.remaining
        return result
    }

    private func skippingWeekend(_ date: Date) -> Date {
        var date = date
        while calendar.isDateInWeekend(date) { date = adding(1, to: date) }
        return date
    }

    // MARK: 시간

    private struct ClockTime {
        var hour: Int
        var minute: Int
        var isAmbiguous = false
        var dayOffset = 0
    }

    private static let koreanHours = [
        "한": 1, "두": 2, "세": 3, "네": 4, "다섯": 5, "여섯": 6,
        "일곱": 7, "여덟": 8, "아홉": 9, "열": 10, "열한": 11, "열두": 12,
    ]

    private func takeEarly(_ text: inout Scanner) -> Int? {
        let ending = #"\s*전(?:에)?\s*(?:미리\s*)?(?:알림|알려\s*줘|알려\s*주기)"#
        let isPositive: ([String?]) -> Bool = { Int($0[1]!)! > 0 }
        if let match = text.take(#"(\d{1,2})\s*시간(?:\s*(반|\d{1,2}\s*분))?"# + ending, where: isPositive) {
            return Int(match[1]!)! * 60 + minutes(match[2])
        }
        if let match = text.take(#"(\d{1,3})\s*분"# + ending, where: isPositive) { return Int(match[1]!)! }
        if let match = text.take(#"(\d{1,2})\s*일"# + ending, where: isPositive) { return Int(match[1]!)! * 1440 }
        return text.take("하루" + ending) != nil || text.take(#"전날\s*(?:미리\s*)?알림"#) != nil ? 1440 : nil
    }

    private func takeRelativeTime(_ text: inout Scanner, now: Date) -> Date? {
        if let match = text.take(#"(\d{1,2})\s*시간(?:\s*(반|\d{1,2}\s*분))?\s*(?:뒤|후)"#) {
            return now.addingTimeInterval(TimeInterval(Int(match[1]!)! * 3600 + minutes(match[2]) * 60))
        }
        if let match = text.take(#"(\d{1,3})\s*분\s*(?:뒤|후)"#) {
            return now.addingTimeInterval(TimeInterval(Int(match[1]!)! * 60))
        }
        return nil
    }

    private func takeTime(_ text: inout Scanner) -> ClockTime? {
        let period = "(?:(오전|오후|새벽|아침|낮|점심|저녁|밤)\\s*)?"
        let valid: ([String?]) -> Bool = { match in
            guard let hour = hour(match[2]) else { return false }
            return hour <= 24 && minutes(match[3]) < 60
        }
        if let match = text.take(period + #"(\d{1,2}):(\d{2})"#, where: valid) {
            return clockTime(period: match[1], hour: match[2]!, minute: minutes(match[3]))
        }
        let hours = #"(\d{1,2}|열한|열두|열|한|두|세|네|다섯|여섯|일곱|여덟|아홉)"#
        // "7시 10분 전 도착"은 7시 10분이 아니다.
        if let match = text.take(period + hours + #"\s*시(?:\s*(반|\d{1,2}\s*분)(?!\s*전(?:에)?(?!\S)))?"#, where: valid) {
            return clockTime(period: match[1], hour: match[2]!, minute: minutes(match[3]))
        }
        if text.take("정오") != nil { return ClockTime(hour: 12, minute: 0) }
        if text.take("자정") != nil { return ClockTime(hour: 0, minute: 0, dayOffset: 1) }
        return nil
    }

    private func hour(_ text: String?) -> Int? {
        text.flatMap { Int($0) ?? Self.koreanHours[$0] }
    }

    private func minutes(_ text: String?) -> Int {
        guard let text else { return 0 }
        return text == "반" ? 30 : Int(text.filter(\.isNumber)) ?? 0
    }

    private func clockTime(period: String?, hour hourText: String, minute: Int) -> ClockTime {
        let hour = hour(hourText)!
        if hour == 24 { return ClockTime(hour: 0, minute: minute, dayOffset: 1) }
        if hour > 12 || hour == 0 { return ClockTime(hour: hour, minute: minute) }
        switch period {
        case "오전", "새벽", "아침":
            return ClockTime(hour: hour % 12, minute: minute)
        case "낮", "점심":
            return ClockTime(hour: hour >= 10 ? hour : hour + 12, minute: minute)
        case "오후", "저녁":
            return ClockTime(hour: hour % 12 + 12, minute: minute)
        case "밤":
            // "오늘 밤 12시·1시"는 날짜로는 다음 날이다.
            return hour == 12 || hour < 6
                ? ClockTime(hour: hour % 12, minute: minute, dayOffset: 1)
                : ClockTime(hour: hour + 12, minute: minute)
        default:
            if hourText.hasPrefix("0") || hour == 12 { return ClockTime(hour: hour, minute: minute) }
            // 1~7시는 오후로, 8~11시는 오전으로 보되 이미 지났으면 오후로 본다.
            return hour <= 7
                ? ClockTime(hour: hour + 12, minute: minute)
                : ClockTime(hour: hour, minute: minute, isAmbiguous: true)
        }
    }

    private func resolve(_ time: ClockTime, on day: Date, now: Date, canMove: Bool, hasExplicitDay: Bool) -> Date {
        let base = adding(time.dayOffset, to: day)
        let due = calendar.date(bySettingHour: time.hour, minute: time.minute, second: 0, of: base)!
        // 자정이 넘어 적은 "밤 1시"는 내일 밤이 아니라 곧 올 1시다.
        if canMove, time.dayOffset > 0 {
            let tonight = adding(-time.dayOffset, to: due)
            if tonight > now { return tonight }
        }
        guard canMove, due <= now else { return due }
        if time.isAmbiguous {
            let evening = due.addingTimeInterval(12 * 3600)
            if evening > now { return evening }
        }
        // "오늘 9시"라고 못 박은 지난 시각은 그대로 두되, 낮에 적은 "오늘 새벽 2시"는 다가오는 새벽을 뜻한다.
        let isDawn = time.hour < 4
        return hasExplicitDay && !isDawn ? due : adding(1, to: due)
    }

    // MARK: 날짜

    private static let weekdays = ["일": 1, "월": 2, "화": 3, "수": 4, "목": 5, "금": 6, "토": 7]

    private func takeRepeat(_ text: inout Scanner, today: Date) -> (RepeatRule, Date?)? {
        if let match = text.take(#"매주\s*([월화수목금토일])요일"#)
            ?? text.take(#"매주\s*([월화수목금토])"#)
            ?? text.take(#"([월화수목금토일])요일\s*마다"#) {
            return (.weekly, next(match[1]!, from: today))
        }
        if text.take("매주") != nil { return (.weekly, nil) }
        if text.take(#"평일\s*마다|매일\s*평일|평일\s*매일"#) != nil { return (.weekdays, nil) }
        if text.take("매일") != nil { return (.daily, nil) }
        if let match = text.take(#"매(?:월|달)\s*(?:(\d{1,2})\s*일|말일)(?:\s*마다)?"#, where: { match in
            match[1].map { (1...31).contains(Int($0)!) } ?? true
        }) {
            let rule = RepeatRule.monthly(day: match[1].flatMap { Int($0) } ?? 31)
            return (rule, rule.next(after: adding(-1, to: today), anchor: today, calendar: calendar))
        }
        if text.take("매월|매달") != nil { return (.monthly(day: calendar.component(.day, from: today)), nil) }
        let isInterval: ([String?]) -> Bool = { match in match[1].map { (1...99).contains(Int($0)!) } ?? true }
        if let match = text.take(#"(?:격주|(\d{1,2})\s*주\s*마다)(?:\s*([월화수목금토일])요일)?"#, where: isInterval) {
            let weeks = match[1].flatMap { Int($0) } ?? 2
            return (weeks == 1 ? .weekly : .every(days: weeks * 7), match[2].map { next($0, from: today) })
        }
        if let match = text.take(#"(?:(\d{1,2})\s*일|이틀|사흘)\s*마다"#, where: isInterval) {
            let days = match[1].flatMap { Int($0) } ?? (match[0]!.contains("이틀") ? 2 : 3)
            return (days == 1 ? .daily : .every(days: days), nil)
        }
        return nil
    }

    private func takeDay(_ text: inout Scanner, today: Date) -> (date: Date, isToday: Bool)? {
        if text.take("오늘") != nil { return (today, true) }
        return takeOtherDay(&text, today: today).map { ($0, false) }
    }

    private func takeOtherDay(_ text: inout Scanner, today: Date) -> Date? {
        for (pattern, days) in [(#"내일\s*모레|모레"#, 2), ("내일", 1), ("글피", 3)] where text.take(pattern) != nil {
            return adding(days, to: today)
        }
        if let match = text.take(#"(\d{1,3}|이틀|사흘)\s*(일|주일|주|달|개월)?\s*(?:뒤|후)"#, where: { match in
            (Int(match[1]!) != nil) == (match[2] != nil)
        }) {
            let count = Int(match[1]!) ?? (match[1] == "이틀" ? 2 : 3)
            switch match[2] {
            case "주일", "주": return adding(count * 7, to: today)
            case "달", "개월": return calendar.date(byAdding: .month, value: count, to: today)
            default: return adding(count, to: today)
            }
        }
        if text.take(#"일주일\s*(?:뒤|후)"#) != nil { return adding(7, to: today) }
        if text.take(#"한\s*달\s*(?:뒤|후)"#) != nil { return calendar.date(byAdding: .month, value: 1, to: today) }

        let monday = adding(-((calendar.component(.weekday, from: today) + 5) % 7), to: today)
        // "다음 주 일 정리"처럼 '일'은 일(work)일 때가 많아 한 글자 요일에서 뺀다.
        if let match = text.take(#"(이번|다음)\s*주\s*(?:([월화수목금토일])요일|([월화수목금토]))"#) {
            let offset = (Self.weekdays[match[2] ?? match[3]!]! + 5) % 7
            let day = adding(offset + (match[1] == "다음" ? 7 : 0), to: monday)
            return day < today ? adding(7, to: day) : day
        }
        if let match = text.take(#"(?:(이번|다음)\s*주\s*)?주말"#) {
            let saturday = adding(match[1] == "다음" ? 12 : 5, to: monday)
            return max(saturday, today)
        }
        if text.take(#"다음\s*주"#) != nil { return adding(7, to: monday) }
        if let match = text.take("([월화수목금토일])요일") {
            return next(match[1]!, from: adding(1, to: today))
        }
        return takeCalendarDate(&text, today: today)
    }

    private func takeCalendarDate(_ text: inout Scanner, today: Date) -> Date? {
        let year = calendar.component(.year, from: today)
        func upcoming(month: Int, day: Int) -> Date? {
            // 2월 29일은 다음 윤년까지 봐야 한다.
            (0...8).lazy.compactMap { date(year + $0, month, day) }.first { $0 >= today }
        }
        for pattern in [#"(\d{1,2})\s*월\s*(\d{1,2})\s*일"#, #"(\d{1,2})/(\d{1,2})"#] {
            if let match = text.take(pattern, where: { upcoming(month: Int($0[1]!)!, day: Int($0[2]!)!) != nil }) {
                return upcoming(month: Int(match[1]!)!, day: Int(match[2]!)!)
            }
        }
        let firstOfMonth = calendar.date(from: calendar.dateComponents([.year, .month], from: today))!
        func dayOfMonth(_ day: Int, from offset: Int) -> Date? {
            (offset...(offset + 2)).lazy.compactMap { months -> Date? in
                let parts = calendar.dateComponents(
                    [.year, .month], from: calendar.date(byAdding: .month, value: months, to: firstOfMonth)!
                )
                return date(parts.year!, parts.month!, day)
            }.first { $0 >= today }
        }
        if let match = text.take(#"다음\s*달\s*(\d{1,2})\s*일"#, where: { dayOfMonth(Int($0[1]!)!, from: 1) != nil }) {
            return dayOfMonth(Int(match[1]!)!, from: 1)
        }
        // "2월 30일"처럼 없는 날짜에서 "30일"만 떼어 읽지 않는다.
        if let match = text.take(#"(?<!월\s)(\d{1,2})일"#, where: { dayOfMonth(Int($0[1]!)!, from: 0) != nil }) {
            return dayOfMonth(Int(match[1]!)!, from: 0)
        }
        return nil
    }

    private func date(_ year: Int, _ month: Int, _ day: Int) -> Date? {
        let parts = DateComponents(year: year, month: month, day: day)
        guard let date = calendar.date(from: parts),
              calendar.dateComponents([.year, .month, .day], from: date) == parts else { return nil }
        return date
    }

    private func next(_ weekday: String, from day: Date) -> Date {
        let distance = (Self.weekdays[weekday]! - calendar.component(.weekday, from: day) + 7) % 7
        return adding(distance, to: day)
    }

    private func adding(_ days: Int, to date: Date) -> Date {
        calendar.date(byAdding: .day, value: days, to: date)!
    }
}

/// 띄어쓰기로 구분된 말만 떼어 낸다. "오늘의집"이나 "7시간" 같은 낱말의 일부는 건드리지 않는다.
private struct Scanner {
    private var text: String

    init(_ text: String) { self.text = text }

    var remaining: String {
        text.split(whereSeparator: \.isWhitespace).joined(separator: " ")
    }

    mutating func take(
        _ pattern: String, particles: Bool = true, where isValid: ([String?]) -> Bool = { _ in true }
    ) -> [String?]? {
        let suffix = particles ? "(?:에는|에|까지|부터)?" : ""
        let regex = try! NSRegularExpression(pattern: #"(?<!\S)(?:"# + pattern + ")" + suffix + #"(?!\S)"#)
        for match in regex.matches(in: text, range: NSRange(text.startIndex..., in: text)) {
            let groups = (0..<match.numberOfRanges).map { index in
                Range(match.range(at: index), in: text).map { String(text[$0]) }
            }
            if isValid(groups) {
                text.replaceSubrange(Range(match.range, in: text)!, with: " ")
                return groups
            }
        }
        return nil
    }

    /// "!여권 갱신"처럼 맨 앞에 붙여 쓴 느낌표
    mutating func takeLeadingMark() -> Bool {
        let trimmed = text.drop(while: \.isWhitespace)
        guard let first = trimmed.first, "!！".contains(first) else { return false }
        text = String(trimmed.dropFirst())
        return true
    }
}

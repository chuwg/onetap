import Foundation

extension Calendar {
    func week(of day: Date) -> [Date] {
        let start = dateInterval(of: .weekOfYear, for: day)!.start
        return (0..<7).map { date(byAdding: .day, value: $0, to: start)! }
    }

    /// 그 달이 걸친 모든 주. 앞뒤 달의 날짜도 들어 있다.
    func monthWeeks(of day: Date) -> [[Date]] {
        let month = dateInterval(of: .month, for: day)!
        var result: [[Date]] = []
        var week = week(of: month.start)
        while week[0] < month.end {
            result.append(week)
            week = self.week(of: date(byAdding: .day, value: 7, to: week[0])!)
        }
        return result
    }
}

/// 월간 위젯에서 누른 날짜를 앱에 넘기는 주소
enum DayLink {
    static func url(for day: Date, calendar: Calendar = .current) -> URL {
        let parts = calendar.dateComponents([.year, .month, .day], from: day)
        return URL(string: "onetap://day/\(parts.year!)/\(parts.month!)/\(parts.day!)")!
    }

    static func day(from url: URL, calendar: Calendar = .current) -> Date? {
        let numbers = url.pathComponents.compactMap(Int.init)
        guard url.scheme == "onetap", url.host() == "day", numbers.count == 3 else { return nil }
        let parts = DateComponents(year: numbers[0], month: numbers[1], day: numbers[2])
        guard parts.isValidDate(in: calendar) else { return nil }
        return calendar.date(from: parts)
    }
}

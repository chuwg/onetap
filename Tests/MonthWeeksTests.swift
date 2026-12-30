import Foundation
import Testing
@testable import onetap

@MainActor
struct MonthWeeksTests {
    let calendar: Calendar = {
        var calendar = Calendar(identifier: .gregorian)
        calendar.timeZone = TimeZone(identifier: "Asia/Seoul")!
        calendar.firstWeekday = 1
        return calendar
    }()

    func date(_ year: Int, _ month: Int, _ day: Int) -> Date {
        calendar.date(from: DateComponents(year: year, month: month, day: day))!
    }

    @Test(arguments: [(2026, 2, 4), (2026, 12, 5), (2027, 1, 6)])
    func 달마다_걸친_주를_빠짐없이_센다(year: Int, month: Int, count: Int) {
        let weeks = calendar.monthWeeks(of: date(year, month, 15))
        #expect(weeks.count == count)
        #expect(weeks.allSatisfy { $0.count == 7 })
        #expect(weeks[0].contains(date(year, month, 1)))
        #expect(weeks.last!.contains(calendar.date(byAdding: .day, value: -1, to: date(year, month + 1, 1))!))
    }

    @Test func 위젯에서_누른_날짜가_그대로_전달된다() {
        let day = date(2027, 1, 3)
        #expect(DayLink.day(from: DayLink.url(for: day, calendar: calendar), calendar: calendar) == day)
    }

    @Test(arguments: ["onetap://day/2026/13/1", "onetap://day/2026/2/30", "onetap://day/오늘", "https://day/2026/12/30"])
    func 잘못된_주소는_무시한다(address: String) {
        #expect(URL(string: address).flatMap { DayLink.day(from: $0, calendar: calendar) } == nil)
    }

    @Test func 날짜를_열면_예정_화면으로_가고_오늘이면_오늘을_따라간다() {
        let router = Router()
        let tomorrow = Calendar.current.date(byAdding: .day, value: 1, to: router.today)!
        router.open(DayLink.url(for: tomorrow))
        #expect(router.tab == .upcoming && router.pickedDay == tomorrow)
        router.open(DayLink.url(for: router.today))
        #expect(router.pickedDay == nil)
    }
}

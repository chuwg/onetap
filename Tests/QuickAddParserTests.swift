import Foundation
import Testing
@testable import onetap

/// 기준 시각은 2026-12-28(월) 14:00. 기대값의 when은 "월/일" 또는 "월/일 시:분", 날짜가 없으면 "-".
struct Sentence: CustomTestStringConvertible, Sendable {
    var input: String
    var title: String
    var when: String
    var list: String?
    var important = false
    var rule: RepeatRule?
    var testDescription: String { input }

    init(_ input: String, _ title: String, _ when: String, list: String? = nil, important: Bool = false, rule: RepeatRule? = nil) {
        (self.input, self.title, self.when) = (input, title, when)
        (self.list, self.important, self.rule) = (list, important, rule)
    }
}

@MainActor
struct QuickAddParserTests {
    nonisolated static let everyday: [Sentence] = [
        .init("장보기", "장보기", "12/28"),
        .init("내일 7시 픽업게임", "픽업게임", "12/29 19:00"),
        .init("내일 오전 7시 조깅", "조깅", "12/29 07:00"),
        .init("모레 치과 예약", "치과 예약", "12/30"),
        .init("금요일까지 보고서 내기", "보고서 내기", "1/1"),
        .init("다음 주 월요일 10시 회의", "회의", "1/4 10:00"),
        .init("이번 주 토요일 가족 외식", "가족 외식", "1/2"),
        .init("1월 5일 자동차 검사", "자동차 검사", "1/5"),
        .init("12/30 택배 보내기", "택배 보내기", "12/30"),
        .init("31일 관리비 내기", "관리비 내기", "12/31"),
        .init("3일 뒤 도서관 책 반납", "도서관 책 반납", "12/31"),
        .init("일주일 뒤 병원 확인", "병원 확인", "1/4"),
        .init("저녁 8시 분리수거", "분리수거", "12/28 20:00"),
        .init("9시 약 먹기", "약 먹기", "12/28 21:00"),
        .init("오전 9시 은행 전화", "은행 전화", "12/29 09:00"),
        .init("내일 14:30 택배 받기", "택배 받기", "12/29 14:30"),
        .init("모레 3시 반에 아이 데리러 가기", "아이 데리러 가기", "12/30 15:30"),
        .init("30분 뒤 빨래 꺼내기", "빨래 꺼내기", "12/28 14:30"),
        .init("2시간 뒤 전화하기", "전화하기", "12/28 16:00"),
        .init("#가족 학교 서류", "학교 서류", "12/28", list: "가족"),
        .init("! 여권 갱신", "여권 갱신", "12/28", important: true),
        .init("내일 #운동 하체 운동 !", "하체 운동", "12/29", list: "운동", important: true),
        .init("매일 물 마시기", "물 마시기", "12/28", rule: .daily),
        .init("매주 금요일 저녁 7시 농구", "농구", "1/1 19:00", rule: .weekly),
        .init("평일마다 오전 8시 영양제", "영양제", "12/29 08:00", rule: .weekdays),
        .init("매월 25일 카드값 확인", "카드값 확인", "1/25", rule: .monthly(day: 25)),
        .init("매달 말일 관리비 내기", "관리비 내기", "12/31", rule: .monthly(day: 31)),
        .init("매월 가계부 정리", "가계부 정리", "12/28", rule: .monthly(day: 28)),
        .init("3일마다 화분 물 주기", "화분 물 주기", "12/28", rule: .every(days: 3)),
        .init("이틀마다 운동", "운동", "12/28", rule: .every(days: 2)),
        .init("격주 금요일 이불 빨래", "이불 빨래", "1/1", rule: .every(days: 14)),
        .init("3주마다 화요일 저녁 7시 모임", "모임", "12/29 19:00", rule: .every(days: 21)),
        .init("언젠가 베란다 정리", "베란다 정리", "-"),
        .init("글피 친구 약속", "친구 약속", "12/31"),
        .init("토요일 아침 10시 브런치", "브런치", "1/2 10:00"),
        .init("다음 달 10일 카드값 확인", "카드값 확인", "1/10"),
        .init("7시간 자기", "7시간 자기", "12/28"),
        .init("오늘의집 주문 확인", "오늘의집 주문 확인", "12/28"),
    ]

    nonisolated static let tricky: [Sentence] = [
        .init("오늘 밤 12시 접수", "접수", "12/29 00:00"),
        .init("오늘 새벽 2시 점검", "점검", "12/29 02:00"),
        .init("내일 새벽 2시 점검", "점검", "12/29 02:00"),
        .init("오늘 오전 9시 약", "약", "12/28 09:00"),
        .init("월요일 회의", "회의", "1/4"),
        .init("다음 주 월급날 확인", "월급날 확인", "1/4"),
        .init("다음 주 일 정리", "일 정리", "1/4"),
        .init("다음 달 3일 정기점검", "정기점검", "1/3"),
        .init("2월 30일 없는 날", "2월 30일 없는 날", "12/28"),
        .init("내일 25시 이상한 시간", "25시 이상한 시간", "12/29"),
        .init("내일 7시 반찬 사기", "반찬 사기", "12/29 19:00"),
        .init("화이팅! 적기", "화이팅! 적기", "12/28"),
        .init("!여권 갱신", "여권 갱신", "12/28", important: true),
        .init("내일 7시 10분 전화하기", "전화하기", "12/29 19:10"),
        .init("일곱시 저녁 준비", "저녁 준비", "12/28 19:00"),
        .init("내일 7시", "", "12/29 19:00"),
        .init("   ", "", "12/28"),
    ]

    let calendar: Calendar = {
        var calendar = Calendar(identifier: .gregorian)
        calendar.timeZone = TimeZone(identifier: "Asia/Seoul")!
        return calendar
    }()

    func date(_ month: Int, _ day: Int, _ hour: Int = 0) -> Date {
        calendar.date(from: DateComponents(year: month == 12 ? 2026 : 2027, month: month, day: day, hour: hour))!
    }

    func when(_ result: QuickAddResult) -> String {
        guard let due = result.due else { return "-" }
        let parts = calendar.dateComponents([.month, .day, .hour, .minute], from: due)
        let day = "\(parts.month!)/\(parts.day!)"
        return result.hasTime ? day + String(format: " %02d:%02d", parts.hour!, parts.minute!) : day
    }

    @Test(arguments: everyday + tricky)
    func 문장을_나눈다(_ sentence: Sentence) {
        let parser = QuickAddParser(clock: DayClock(calendar: calendar))
        let result = parser.parse(sentence.input, now: date(12, 28, 14))
        #expect(result.title == sentence.title)
        #expect(when(result) == sentence.when)
        #expect(result.listName == sentence.list)
        #expect(result.isImportant == sentence.important)
        #expect(result.repeatRule == sentence.rule)
    }

    @Test(arguments: [
        ("내일 7시 픽업게임 1시간 전 알림", "픽업게임", "12/29 19:00", 60),
        ("10분 전에 알려줘 저녁 8시 약", "약", "12/28 20:00", 10),
        ("1월 5일 10시 치과 2일 전 알림", "치과", "1/5 10:00", 2880),
        ("매주 금요일 저녁 7시 농구 1시간 반 전 미리 알림", "농구", "1/1 19:00", 90),
        ("모레 3시 면접 하루 전 알림", "면접", "12/30 15:00", 1440),
        ("모레 3시 면접 전날 알림", "면접", "12/30 15:00", 1440),
        ("내일 회의 1시간 전 알림", "회의 1시간 전 알림", "12/29", nil),
        ("내일 7시 10분 전 도착", "10분 전 도착", "12/29 19:00", nil),
    ] as [(String, String, String, Int?)])
    func 미리_알림을_알아듣는다(_ input: String, _ title: String, _ expected: String, _ minutes: Int?) {
        let result = QuickAddParser(clock: DayClock(calendar: calendar)).parse(input, now: date(12, 28, 14))
        #expect(result.title == title)
        #expect(when(result) == expected)
        #expect(result.earlyMinutes == minutes)
    }

    @Test(arguments: [
        ("장보기", "1/2"), ("오전 9시 산책", "1/2 09:00"), ("내일 장보기", "12/29"), ("오늘 장보기", "12/28"), ("30분 뒤 빨래", "12/28 14:30"),
    ])
    func 고른_날에서_추가하면_날짜를_안_적은_것만_그날로_간다(_ input: String, _ expected: String) {
        let parser = QuickAddParser(clock: DayClock(calendar: calendar))
        #expect(when(parser.parse(input, now: date(12, 28, 14), fallback: .day(date(1, 2)))) == expected)
    }

    @Test(arguments: [("베란다 정리", "-"), ("내일 베란다 정리", "12/29"), ("7시 전화", "12/28 19:00")])
    func 언젠가에서_추가하면_날짜가_없다(_ input: String, _ expected: String) {
        let parser = QuickAddParser(clock: DayClock(calendar: calendar))
        #expect(when(parser.parse(input, now: date(12, 28, 14), fallback: .someday)) == expected)
    }

    @Test(arguments: [
        ("장보기", "12/29"), ("내일 장보기", "12/30"), ("7시 운동", "12/29 19:00"), ("오늘 7시 운동", "12/29 19:00"),
        ("새벽 2시 점검", "12/29 02:00"), ("밤 2시 점검", "12/29 02:00"), ("오늘 밤 12시 접수", "12/30 00:00"),
        ("자정 접수", "12/30 00:00"), ("내일 밤 2시 점검", "12/31 02:00"),
    ])
    func 새벽_1시에는_이미_새날이다(_ input: String, _ expected: String) {
        let parser = QuickAddParser(clock: DayClock(calendar: calendar))
        #expect(when(parser.parse(input, now: date(12, 29, 1))) == expected)
    }

    @Test(arguments: [("평일마다 오전 9시 약", "1/4 09:00"), ("평일마다 저녁 9시 약", "1/1 21:00"), ("평일마다 약", "1/1")])
    func 금요일_오후에_적은_평일마다는_주말을_건너뛴다(_ input: String, _ expected: String) {
        let parser = QuickAddParser(clock: DayClock(calendar: calendar))
        #expect(when(parser.parse(input, now: date(1, 1, 14))) == expected)
    }

    @Test func 인식을_끄면_제목에_남는다() {
        let parser = QuickAddParser(clock: DayClock(calendar: calendar))
        let result = parser.parse("내일 7시 영화", now: date(12, 28, 14), ignoring: [.day])
        #expect(result.title == "내일 영화")
        #expect(when(result) == "12/28 19:00")
    }
}

import XCTest

final class UpcomingUITests: XCTestCase {
    @MainActor
    private func attach(_ app: XCUIApplication, _ name: String) {
        let shot = XCTAttachment(screenshot: app.screenshot())
        shot.name = name
        shot.lifetime = .keepAlways
        add(shot)
    }

    @MainActor
    private func day(_ offset: Int, in app: XCUIApplication) -> XCUIElement {
        let date = Calendar.current.date(byAdding: .day, value: offset, to: Date())!
        let parts = Calendar.current.dateComponents([.month, .day], from: date)
        return app.buttons["day-\(parts.month!)-\(parts.day!)"]
    }

    @MainActor
    private func openMonth() -> XCUIApplication {
        let app = XCUIApplication()
        app.launchArguments = ["-sample"]
        app.launch()
        XCTAssertTrue(app.buttons["장보기 완료"].waitForExistence(timeout: 10))
        attach(app, "today")
        app.tabBars.buttons["예정"].tap()
        XCTAssertTrue(app.buttons["toggleMonth"].waitForExistence(timeout: 5))
        attach(app, "week")
        app.buttons["toggleMonth"].tap()
        XCTAssertTrue(day(1, in: app).waitForExistence(timeout: 5))
        return app
    }

    @MainActor
    func test_날짜를_골라_보고_그날로_추가한다() {
        let app = openMonth()
        day(1, in: app).tapWhenStill()
        XCTAssertTrue(app.buttons["세탁소 들르기 완료"].waitForExistence(timeout: 5))
        XCTAssertFalse(app.buttons["장보기 완료"].exists)
        attach(app, "month")

        app.buttons["할 일 추가"].tap()
        XCTAssertTrue(app.textFields["quickAddField"].waitForExistence(timeout: 5))
        app.typeText("꽃 사기\n")
        XCTAssertTrue(app.staticTexts["추가했어요: 꽃 사기 · 내일"].waitForExistence(timeout: 5))
        app.coordinate(withNormalizedOffset: CGVector(dx: 0.5, dy: 0.1)).tap()
        XCTAssertTrue(app.buttons["꽃 사기 완료"].waitForExistence(timeout: 5))
    }

    @MainActor
    func test_끌어서_다른_날로_옮긴다() {
        let app = openMonth()
        day(1, in: app).tapWhenStill()
        let row = app.buttons["상세 세탁소 들르기"]
        XCTAssertTrue(row.waitForExistence(timeout: 5))
        row.press(forDuration: 1, thenDragTo: day(2, in: app), withVelocity: .slow, thenHoldForDuration: 0.5)
        XCTAssertTrue(app.buttons["되돌리기"].waitForExistence(timeout: 5))
        attach(app, "dragged")
        XCTAssertFalse(app.buttons["세탁소 들르기 완료"].exists)
        day(2, in: app).tapWhenStill()
        XCTAssertTrue(app.buttons["세탁소 들르기 완료"].waitForExistence(timeout: 5))
    }

    /// 곧 자정이 되는 시간대로 앱을 켜서, 켜 둔 채 날짜가 바뀌는 것을 본다.
    @MainActor
    func test_켜_둔_채_자정이_지나면_오늘이_바뀐다() throws {
        var utc = Calendar(identifier: .gregorian)
        utc.timeZone = .gmt
        // 시간대는 분 단위라, 30~89초 뒤에 자정이 오도록 맞춘다.
        let target = Date().addingTimeInterval(30)
        let parts = utc.dateComponents([.hour, .minute], from: target)
        let left = 1439 - (parts.hour! * 60 + parts.minute!)
        let offset = left > 14 * 60 ? left - 1440 : left
        let name = String(format: "GMT%@%02d%02d", offset < 0 ? "-" : "+", abs(offset) / 60, abs(offset) % 60)
        var local = Calendar(identifier: .gregorian)
        local.timeZone = try XCTUnwrap(TimeZone(identifier: name))
        func id(_ date: Date) -> String {
            let day = local.dateComponents([.month, .day], from: date)
            return "day-\(day.month!)-\(day.day!)"
        }
        let midnight = local.startOfDay(for: Date().addingTimeInterval(86400))

        let app = XCUIApplication()
        app.launchArguments = ["-sample"]
        app.launchEnvironment["TZ"] = name
        app.launch()
        app.tabBars.buttons["예정"].tap()
        let before = app.buttons[id(Date())]
        XCTAssertTrue(before.waitForExistence(timeout: 10))
        XCTAssertTrue(before.isSelected)
        XCTAssertGreaterThan(midnight.timeIntervalSinceNow, 0, "자정 전에 확인하지 못했다")

        let after = app.buttons[id(midnight)]
        let changed = expectation(for: NSPredicate(format: "exists == true AND selected == true"), evaluatedWith: after)
        wait(for: [changed], timeout: midnight.timeIntervalSinceNow + 10)
        attach(app, "midnight")
        app.tabBars.buttons["오늘"].tap()
        XCTAssertTrue(app.staticTexts["지난 할 일"].waitForExistence(timeout: 5))
        attach(app, "newday")
    }
}

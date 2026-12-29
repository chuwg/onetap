import XCTest

final class UpcomingUITests: XCTestCase {
    @MainActor
    private func attach(_ app: XCUIApplication, _ name: String) {
        let shot = XCTAttachment(screenshot: app.screenshot())
        shot.name = name
        shot.lifetime = .keepAlways
        add(shot)
    }

    /// 앱처럼 새벽 4시에 바뀌는 오늘을 기준으로 센다.
    @MainActor
    private func day(_ offset: Int, in app: XCUIApplication) -> XCUIElement {
        let date = Calendar.current.date(byAdding: .day, value: offset, to: Date().addingTimeInterval(-4 * 3600))!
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
        day(1, in: app).tap()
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
        day(1, in: app).tap()
        let row = app.buttons["상세 세탁소 들르기"]
        XCTAssertTrue(row.waitForExistence(timeout: 5))
        row.press(forDuration: 1, thenDragTo: day(2, in: app), withVelocity: .slow, thenHoldForDuration: 0.5)
        XCTAssertTrue(app.buttons["되돌리기"].waitForExistence(timeout: 5))
        attach(app, "dragged")
        XCTAssertFalse(app.buttons["세탁소 들르기 완료"].exists)
        day(2, in: app).tap()
        XCTAssertTrue(app.buttons["세탁소 들르기 완료"].waitForExistence(timeout: 5))
    }
}

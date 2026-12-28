import XCTest

final class TodayUITests: XCTestCase {
    @MainActor
    func test_체크하면_완료로_옮겨지고_취소하면_돌아온다() {
        let app = XCUIApplication()
        app.launchArguments = ["-sample"]
        app.launch()

        XCTAssertTrue(app.buttons["장보기 완료"].waitForExistence(timeout: 10))
        XCTAssertFalse(app.staticTexts["내일 할 일(보이면 안 됨)"].exists)

        app.buttons["장보기 완료"].tap()
        XCTAssertTrue(app.staticTexts["완료 2개"].waitForExistence(timeout: 5))
        XCTAssertTrue(app.buttons["장보기 완료"].waitForNonExistence(timeout: 5))

        app.staticTexts["완료 2개"].tap()
        let undo = app.buttons["장보기 완료 취소"]
        XCTAssertTrue(undo.waitForExistence(timeout: 5))
        let shot = XCTAttachment(screenshot: app.screenshot())
        shot.name = "completed"
        shot.lifetime = .keepAlways
        add(shot)

        undo.tap()
        XCTAssertTrue(app.buttons["장보기 완료"].waitForExistence(timeout: 5))
        XCTAssertTrue(app.staticTexts["완료 1개"].exists)
    }
}

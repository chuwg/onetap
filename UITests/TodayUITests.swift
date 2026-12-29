import XCTest

final class TodayUITests: XCTestCase {
    @MainActor
    func test_체크하면_완료로_옮겨지고_취소하면_돌아온다() {
        let app = XCUIApplication()
        app.launchArguments = ["-sample"]
        app.launch()

        XCTAssertTrue(app.buttons["장보기 완료"].waitForExistence(timeout: 10))
        XCTAssertFalse(app.buttons["세탁소 들르기 완료"].exists)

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

    @MainActor
    func test_지난_할일을_한_번에_오늘로_옮긴다() {
        let app = XCUIApplication()
        app.launchArguments = ["-sample"]
        app.launch()
        XCTAssertTrue(app.buttons["모두 오늘로"].waitForExistence(timeout: 10))
        app.buttons["모두 오늘로"].tap()
        XCTAssertTrue(app.staticTexts["지난 할 일"].waitForNonExistence(timeout: 5))
        XCTAssertTrue(app.buttons["관리비 내기 완료"].exists)
        app.buttons["되돌리기"].tap()
        XCTAssertTrue(app.staticTexts["지난 할 일"].waitForExistence(timeout: 5))
    }

    @MainActor
    func test_일정이_보이고_설정이_열린다() {
        let app = XCUIApplication()
        app.launchArguments = ["-sample"]
        app.launch()
        let event = app.descendants(matching: .any).matching(NSPredicate(format: "label CONTAINS '가족 저녁'")).firstMatch
        XCTAssertTrue(event.waitForExistence(timeout: 10))
        app.buttons["설정"].tap()
        XCTAssertTrue(app.switches["캘린더 일정 함께 보기"].waitForExistence(timeout: 5))
        app.buttons["완료"].firstMatch.tap()
        XCTAssertTrue(app.switches["캘린더 일정 함께 보기"].waitForNonExistence(timeout: 5))
    }
}

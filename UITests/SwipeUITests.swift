import XCTest

final class SwipeUITests: XCTestCase {
    @MainActor
    private func launch() -> XCUIApplication {
        let app = XCUIApplication()
        app.launchArguments = ["-sample"]
        app.launch()
        XCTAssertTrue(app.buttons["장보기 완료"].waitForExistence(timeout: 10))
        return app
    }

    @MainActor
    private func row(_ app: XCUIApplication, _ title: String) -> XCUIElement {
        app.cells.containing(NSPredicate(format: "label == %@", "\(title) 완료")).firstMatch
    }

    @MainActor
    private func attach(_ app: XCUIApplication, _ name: String) {
        let shot = XCTAttachment(screenshot: app.screenshot())
        shot.name = name
        shot.lifetime = .keepAlways
        add(shot)
    }

    @MainActor
    func test_오른쪽으로_밀면_완료되고_되돌릴_수_있다() {
        let app = launch()
        let check = app.buttons["장보기 완료"]
        let cell = row(app, "장보기")
        cell.coordinate(withNormalizedOffset: CGVector(dx: 0.1, dy: 0.5))
            .press(forDuration: 0.05, thenDragTo: cell.coordinate(withNormalizedOffset: CGVector(dx: 0.95, dy: 0.5)))
        XCTAssertTrue(app.staticTexts["완료했어요"].waitForExistence(timeout: 3))
        app.buttons["되돌리기"].tap()
        XCTAssertTrue(check.waitForExistence(timeout: 5))
        XCTAssertTrue(app.staticTexts["완료 1개"].exists)

        check.tap()
        XCTAssertTrue(app.staticTexts["완료했어요"].waitForExistence(timeout: 3))
        attach(app, "notice")
        XCTAssertTrue(app.staticTexts["완료했어요"].waitForNonExistence(timeout: 6), "안내는 저절로 사라져야 한다")
        XCTAssertTrue(app.staticTexts["완료 2개"].exists)
    }

    @MainActor
    func test_왼쪽으로_밀면_미룰_수_있다() {
        let app = launch()
        row(app, "픽업게임").swipeLeft(velocity: .slow)
        XCTAssertTrue(app.buttons["내일"].waitForExistence(timeout: 3))
        attach(app, "swipe")
        app.buttons["내일"].tap()
        XCTAssertTrue(app.staticTexts["내일로 옮겼어요"].waitForExistence(timeout: 3))
        app.buttons["되돌리기"].tap()
        XCTAssertTrue(app.buttons["픽업게임 완료"].waitForExistence(timeout: 5))

        row(app, "관리비 내기").swipeLeft(velocity: .slow)
        app.buttons["날짜"].tap()
        XCTAssertTrue(app.buttons["옮기기"].waitForExistence(timeout: 5))
        attach(app, "sheet")
        app.buttons["옮기기"].tap()
        XCTAssertTrue(app.buttons["되돌리기"].waitForExistence(timeout: 3))
        attach(app, "moved")
        XCTAssertTrue(app.buttons["관리비 내기 완료"].waitForNonExistence(timeout: 5))
        XCTAssertFalse(app.staticTexts["지난 할 일"].exists)
    }
}

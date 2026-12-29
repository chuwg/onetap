import XCTest

final class ListsUITests: XCTestCase {
    @MainActor
    private func attach(_ app: XCUIApplication, _ name: String) {
        let shot = XCTAttachment(screenshot: app.screenshot())
        shot.name = name
        shot.lifetime = .keepAlways
        add(shot)
    }

    @MainActor
    private func openLists() -> XCUIApplication {
        let app = XCUIApplication()
        app.launchArguments = ["-sample"]
        app.launch()
        XCTAssertTrue(app.tabBars.buttons["목록"].waitForExistence(timeout: 10))
        app.tabBars.buttons["목록"].tap()
        XCTAssertTrue(app.staticTexts["언젠가"].waitForExistence(timeout: 5))
        return app
    }

    @MainActor
    func test_언젠가에서_오늘로_당긴다() {
        let app = openLists()
        attach(app, "lists")
        app.staticTexts["언젠가"].tap()
        let row = app.cells.containing(NSPredicate(format: "label == '베란다 정리 완료'")).firstMatch
        XCTAssertTrue(row.waitForExistence(timeout: 5))
        attach(app, "someday")
        row.swipeLeft(velocity: .slow)
        app.collectionViews.buttons["오늘"].firstMatch.tap()
        XCTAssertTrue(app.staticTexts["오늘로 옮겼어요"].waitForExistence(timeout: 5))
        XCTAssertTrue(app.staticTexts["아직 비어 있어요"].waitForExistence(timeout: 5))
        attach(app, "empty")
        app.tabBars.buttons["오늘"].tap()
        XCTAssertTrue(app.buttons["베란다 정리 완료"].waitForExistence(timeout: 5))
    }

    @MainActor
    func test_목록을_만들고_안에서_추가하고_지운다() {
        let app = openLists()
        app.buttons["새 목록"].tap()
        XCTAssertTrue(app.alerts.textFields.firstMatch.waitForExistence(timeout: 5))
        app.typeText("독서")
        app.alerts.buttons["저장"].tap()
        XCTAssertTrue(app.staticTexts["독서"].waitForExistence(timeout: 5))
        app.staticTexts["독서"].tap()
        XCTAssertTrue(app.navigationBars["독서"].waitForExistence(timeout: 5))

        app.buttons["할 일 추가"].tap()
        XCTAssertTrue(app.textFields["quickAddField"].waitForExistence(timeout: 5))
        app.typeText("소설 읽기")
        XCTAssertTrue(app.buttons["독서"].exists, "보던 목록이 칩으로 보여야 한다")
        app.typeText("\n")
        XCTAssertTrue(app.staticTexts["추가했어요: 소설 읽기 · 오늘"].waitForExistence(timeout: 5))
        app.coordinate(withNormalizedOffset: CGVector(dx: 0.5, dy: 0.15)).tap()
        XCTAssertTrue(app.buttons["소설 읽기 완료"].waitForExistence(timeout: 5))

        app.navigationBars.buttons.firstMatch.tap()
        XCTAssertTrue(app.staticTexts["언젠가"].waitForExistence(timeout: 5))
        app.cells.containing(NSPredicate(format: "label == '독서'")).firstMatch.swipeLeft(velocity: .slow)
        app.buttons["삭제"].firstMatch.tap()
        XCTAssertTrue(app.staticTexts["목록만 지웠어요"].waitForExistence(timeout: 5))
        XCTAssertFalse(app.staticTexts["독서"].exists)
        app.tabBars.buttons["오늘"].tap()
        XCTAssertTrue(app.buttons["소설 읽기 완료"].waitForExistence(timeout: 5), "목록을 지워도 할 일은 남아야 한다")
    }
}

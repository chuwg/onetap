import XCTest

final class DetailUITests: XCTestCase {
    @MainActor
    private func open(_ title: String, in app: XCUIApplication) {
        let row = app.buttons["상세 \(title)"]
        XCTAssertTrue(row.waitForExistence(timeout: 10))
        row.tap()
        XCTAssertTrue(app.textFields["detailTitle"].waitForExistence(timeout: 5))
    }

    @MainActor
    private func attach(_ app: XCUIApplication, _ name: String) {
        let shot = XCTAttachment(screenshot: app.screenshot())
        shot.name = name
        shot.lifetime = .keepAlways
        add(shot)
    }

    @MainActor
    func test_고치고_저장한다() {
        let app = XCUIApplication()
        app.launchArguments = ["-sample"]
        app.launch()
        open("장보기", in: app)
        XCTAssertFalse(app.buttons["저장"].isEnabled)

        let title = app.textFields["detailTitle"]
        title.coordinate(withNormalizedOffset: CGVector(dx: 0.95, dy: 0.5)).tap()
        title.typeText(" 목록")
        let note = app.descendants(matching: .any)["detailNote"].firstMatch
        note.tap()
        note.typeText("우유, 달걀")
        app.switches["시간"].switches.firstMatch.tap()
        app.switches["중요"].switches.firstMatch.tap()
        attach(app, "detail")
        app.buttons["저장"].tap()

        XCTAssertTrue(app.buttons["장보기 목록 완료"].waitForExistence(timeout: 5))
        attach(app, "edited")
        open("장보기 목록", in: app)
        XCTAssertEqual(app.descendants(matching: .any)["detailNote"].firstMatch.value as? String, "우유, 달걀")
        XCTAssertEqual(app.switches["시간"].value as? String, "1")
        app.buttons["취소"].tap()
        XCTAssertTrue(app.textFields["detailTitle"].waitForNonExistence(timeout: 5))
    }

    @MainActor
    func test_취소하면_그대로이고_삭제는_되돌릴_수_있다() {
        let app = XCUIApplication()
        app.launchArguments = ["-sample"]
        app.launch()
        open("학교 서류", in: app)
        let title = app.textFields["detailTitle"]
        title.coordinate(withNormalizedOffset: CGVector(dx: 0.95, dy: 0.5)).tap()
        title.typeText("X")
        app.buttons["취소"].tap()
        XCTAssertTrue(app.buttons["학교 서류 완료"].waitForExistence(timeout: 5))

        open("학교 서류", in: app)
        app.swipeUp()
        app.buttons["할 일 삭제"].tap()
        XCTAssertTrue(app.staticTexts["삭제했어요"].waitForExistence(timeout: 5))
        XCTAssertFalse(app.buttons["학교 서류 완료"].exists)
        app.buttons["되돌리기"].tap()
        XCTAssertTrue(app.buttons["학교 서류 완료"].waitForExistence(timeout: 5))
    }

    @MainActor
    func test_며칠마다_반복을_고른다() {
        let app = XCUIApplication()
        app.launchArguments = ["-sample"]
        app.launch()
        XCTAssertTrue(app.buttons["상세 장보기"].waitForExistence(timeout: 10))
        app.buttons["상세 장보기"].tap()
        let menu = app.buttons.matching(NSPredicate(format: "label CONTAINS '반복'")).firstMatch
        XCTAssertTrue(menu.waitForExistence(timeout: 5))
        menu.tap()
        XCTAssertTrue(app.buttons["평일마다"].waitForExistence(timeout: 5))
        app.buttons["3일마다"].tap()
        XCTAssertTrue(app.steppers.firstMatch.waitForExistence(timeout: 5))
        app.steppers.firstMatch.buttons.element(boundBy: 1).tap()
        app.buttons["저장"].tap()
        XCTAssertTrue(app.textFields["detailTitle"].waitForNonExistence(timeout: 5))
        app.buttons["상세 장보기"].tap()
        XCTAssertTrue(app.staticTexts["4일 간격"].waitForExistence(timeout: 5))
    }

    @MainActor
    func test_미리_알림을_고른다() {
        let app = XCUIApplication()
        app.launchArguments = ["-sample"]
        app.launch()
        open("병원 전화", in: app)
        let menu = app.buttons.matching(NSPredicate(format: "label CONTAINS '미리 알림'")).firstMatch
        menu.tap()
        XCTAssertTrue(app.buttons["1시간 전"].waitForExistence(timeout: 5))
        app.buttons["1시간 전"].tap()
        attach(app, "early")
        app.buttons["저장"].tap()
        XCTAssertTrue(app.textFields["detailTitle"].waitForNonExistence(timeout: 5))
        open("병원 전화", in: app)
        XCTAssertTrue(app.buttons.matching(NSPredicate(format: "label CONTAINS '1시간 전'")).firstMatch.exists)
    }
}

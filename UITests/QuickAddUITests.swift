import XCTest

final class QuickAddUITests: XCTestCase {
    @MainActor
    private func openQuickAdd(_ app: XCUIApplication) -> XCUIElement {
        XCTAssertTrue(app.buttons["할 일 추가"].waitForExistence(timeout: 10))
        app.buttons["할 일 추가"].tap()
        let field = app.textFields["quickAddField"]
        XCTAssertTrue(field.waitForExistence(timeout: 5))
        XCTAssertTrue(app.keyboards.firstMatch.waitForExistence(timeout: 5), "키보드가 바로 올라와야 한다")
        // 새 시뮬레이터에서 iOS가 한 번 띄우는 키보드 안내창
        let tip = app.buttons.matching(NSPredicate(format: "label IN {'Continue', '계속'}")).firstMatch
        if tip.waitForExistence(timeout: 1) { tip.tap() }
        return field
    }

    /// 앱은 기기의 12·24시간 설정을 따르므로 둘 다 받아들인다.
    @MainActor
    private func timeChip(_ app: XCUIApplication, _ labels: String...) -> XCUIElement {
        app.buttons.matching(NSPredicate(format: "label IN %@", labels)).firstMatch
    }

    @MainActor
    private func attach(_ app: XCUIApplication, _ name: String) {
        let shot = XCTAttachment(screenshot: app.screenshot())
        shot.name = name
        shot.lifetime = .keepAlways
        add(shot)
    }

    @MainActor
    func test_이어서_적고_칩으로_고친다() {
        let app = XCUIApplication()
        app.launchArguments = ["-sample"]
        app.launch()
        _ = openQuickAdd(app)

        // 다시 누르지 않고 이어서 입력해 창과 키보드가 열린 채인지 본다.
        app.typeText("내일 7시 #가족 영화 보기 !")
        XCTAssertTrue(app.staticTexts["제목: 영화 보기"].waitForExistence(timeout: 5))
        for chip in ["내일", "가족", "중요"] {
            XCTAssertTrue(app.buttons[chip].exists, "\(chip) 칩")
        }
        XCTAssertTrue(timeChip(app, "오후 7:00", "19:00").exists, "시간 칩")
        attach(app, "chips")
        app.typeText("\n")
        XCTAssertTrue(app.staticTexts["추가했어요: 영화 보기 · 내일"].waitForExistence(timeout: 5))

        app.typeText("모레 우유 사기")
        app.buttons["모레"].tap()
        attach(app, "menu")
        // 탭 막대에도 "오늘"이 있어 메뉴 쪽을 고른다.
        app.buttons.matching(identifier: "오늘").allElementsBoundByIndex.last { $0.isHittable }?.tap()
        XCTAssertTrue(app.staticTexts["제목: 우유 사기"].waitForExistence(timeout: 5))
        app.typeText("\n")
        XCTAssertTrue(app.staticTexts["추가했어요: 우유 사기 · 오늘"].waitForExistence(timeout: 5))

        app.coordinate(withNormalizedOffset: CGVector(dx: 0.5, dy: 0.2)).tap()
        XCTAssertTrue(app.textFields["quickAddField"].waitForNonExistence(timeout: 5))
        XCTAssertTrue(app.buttons["우유 사기 완료"].waitForExistence(timeout: 5))
        XCTAssertFalse(app.buttons["영화 보기 완료"].exists, "내일 할 일은 오늘 화면에 없어야 한다")
        attach(app, "today")
    }

    @MainActor
    func test_앱을_껐다_켜도_남아_있다() {
        let title = "저장 확인 \(Int.random(in: 1000...9999))"
        let app = XCUIApplication()
        app.launch()
        _ = openQuickAdd(app)
        app.typeText(title + "\n")
        XCTAssertTrue(app.staticTexts["추가했어요: \(title) · 오늘"].waitForExistence(timeout: 5))
        app.terminate()
        app.launch()
        let check = app.buttons["\(title) 완료"]
        XCTAssertTrue(check.waitForExistence(timeout: 10))
        check.tap()
        XCTAssertTrue(check.waitForNonExistence(timeout: 5))
    }

    /// 한글은 조합 중에 엔터를 누르면 마지막 글자가 다음 입력에 남을 수 있다.
    @MainActor
    func test_한글_자판으로_이어서_적는다() throws {
        let app = XCUIApplication()
        app.launchArguments = ["-sample"]
        app.launch()
        _ = openQuickAdd(app)
        try XCTSkipUnless(app.keys["ㅈ"].waitForExistence(timeout: 3), "시뮬레이터에 한국어 자판이 없다")

        func press(_ keys: String) {
            for key in keys { app.keys[String(key)].tap() }
        }
        func enter() {
            app.keyboards.buttons.matching(NSPredicate(format: "label IN {'완료', 'Done', 'done'}")).firstMatch.tap()
        }
        press("ㅈㅏㅇㅂㅗㄱㅣ")
        XCTAssertTrue(app.staticTexts["제목: 장보기"].waitForExistence(timeout: 5))
        enter()
        XCTAssertTrue(app.staticTexts["추가했어요: 장보기 · 오늘"].waitForExistence(timeout: 5))
        press("ㅇㅜㅇㅠ")
        attach(app, "hangul")
        XCTAssertTrue(app.staticTexts["제목: 우유"].waitForExistence(timeout: 5))
        enter()
        XCTAssertTrue(app.staticTexts["추가했어요: 우유 · 오늘"].waitForExistence(timeout: 5))
    }

    @MainActor
    func test_날짜와_시간을_골라_고친다() {
        let app = XCUIApplication()
        app.launchArguments = ["-sample"]
        app.launch()
        _ = openQuickAdd(app)

        app.typeText("모레 카페")
        app.buttons["모레"].tap()
        app.buttons["인식하지 않고 제목에 두기"].tap()
        XCTAssertTrue(app.staticTexts["제목: 모레 카페"].waitForExistence(timeout: 5))
        XCTAssertTrue(app.buttons["오늘"].exists)
        app.typeText("\n")
        XCTAssertTrue(app.staticTexts["추가했어요: 모레 카페 · 오늘"].waitForExistence(timeout: 5))

        app.typeText("내일 오후 7시 은행")
        timeChip(app, "오후 7:00", "19:00").tap()
        app.buttons["시간 고치기…"].tap()
        let hour24 = app.pickerWheels.matching(NSPredicate(format: "value BEGINSWITH '19'")).firstMatch
        let hour12 = app.pickerWheels.matching(NSPredicate(format: "value BEGINSWITH '7'")).firstMatch
        XCTAssertTrue(app.pickerWheels.firstMatch.waitForExistence(timeout: 5))
        if hour24.exists {
            hour24.adjust(toPickerWheelValue: "20")
        } else {
            hour12.adjust(toPickerWheelValue: "8")
        }
        attach(app, "timePicker")
        app.buttons["완료"].firstMatch.tap()
        XCTAssertTrue(timeChip(app, "오후 8:00", "20:00").waitForExistence(timeout: 5))

        app.buttons["내일"].tap()
        app.buttons["날짜 고르기…"].tap()
        XCTAssertTrue(app.datePickers.firstMatch.waitForExistence(timeout: 5))
        app.buttons.matching(NSPredicate(format: "label IN {'다음 달', 'Next Month'}")).firstMatch.tap()
        app.datePickers.buttons.matching(NSPredicate(format: "label CONTAINS '15일'")).firstMatch.tap()
        attach(app, "datePicker")
        app.buttons["완료"].firstMatch.tap()
        let chip = app.buttons.matching(NSPredicate(format: "label CONTAINS '15일'")).firstMatch
        XCTAssertTrue(chip.waitForExistence(timeout: 5))
        XCTAssertTrue(timeChip(app, "오후 8:00", "20:00").exists, "날짜를 바꿔도 고친 시간이 남아야 한다")
        XCTAssertTrue(app.keyboards.firstMatch.waitForExistence(timeout: 5), "고른 뒤 바로 이어서 적을 수 있어야 한다")
        attach(app, "picked")
    }

    @MainActor
    func test_시간_칩에서_미리_알림을_고른다() {
        let app = XCUIApplication()
        app.launchArguments = ["-sample"]
        app.launch()
        _ = openQuickAdd(app)
        app.typeText("내일 7시 회의")
        let chip = app.buttons.matching(NSPredicate(format: "label CONTAINS '7:00' OR label CONTAINS '19:00'")).firstMatch
        XCTAssertTrue(chip.waitForExistence(timeout: 5))
        chip.tap()
        let menu = app.buttons.matching(NSPredicate(format: "label BEGINSWITH '미리 알림'")).firstMatch
        XCTAssertTrue(menu.waitForExistence(timeout: 5))
        menu.tap()
        XCTAssertTrue(app.buttons["10분 전"].waitForExistence(timeout: 5))
        app.buttons["10분 전"].tap()
        XCTAssertTrue(app.buttons.matching(NSPredicate(format: "label CONTAINS '· 10분 전'")).firstMatch.waitForExistence(timeout: 5))
    }
}

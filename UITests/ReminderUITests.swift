import XCTest

/// 실제 저장소와 실제 알림을 쓴다. 권한은 기기마다 한 번만 물으므로 이미 정해졌으면 그대로 간다.
final class ReminderUITests: XCTestCase {
    private let springboard = "com.apple.springboard"

    @MainActor
    private func attach(_ name: String) {
        let shot = XCTAttachment(screenshot: XCUIScreen.main.screenshot())
        shot.name = name
        shot.lifetime = .keepAlways
        add(shot)
    }

    @MainActor
    private func add(_ text: String, in app: XCUIApplication) {
        app.buttons["할 일 추가"].tap()
        XCTAssertTrue(app.textFields["quickAddField"].waitForExistence(timeout: 5))
        let tip = app.buttons.matching(NSPredicate(format: "label IN {'Continue', '계속'}")).firstMatch
        if tip.waitForExistence(timeout: 1) { tip.tap() }
        app.typeText(text + "\n")
        let allow = XCUIApplication(bundleIdentifier: springboard).alerts.buttons
            .matching(NSPredicate(format: "label IN {'허용', 'Allow'}")).firstMatch
        if allow.waitForExistence(timeout: 3) {
            attach("ask")
            allow.tap()
        }
        app.coordinate(withNormalizedOffset: CGVector(dx: 0.5, dy: 0.1)).tap()
        XCTAssertTrue(app.textFields["quickAddField"].waitForNonExistence(timeout: 5))
    }

    @MainActor
    func test_적은_시각에_알림이_오고_끝낸_일은_안_온다() {
        let app = XCUIApplication()
        app.launch()
        XCTAssertTrue(app.buttons["할 일 추가"].waitForExistence(timeout: 10))
        let id = Int.random(in: 1000...9999)
        add("1분 뒤 끝낸 일 \(id)", in: app)
        app.buttons["끝낸 일 \(id) 완료"].tap()
        add("1분 뒤 알림 확인 \(id)", in: app)
        XCUIDevice.shared.press(.home)

        let home = XCUIApplication(bundleIdentifier: springboard)
        func banner(_ title: String) -> XCUIElement {
            home.descendants(matching: .any).matching(NSPredicate(format: "label CONTAINS %@", title)).firstMatch
        }
        XCTAssertTrue(banner("알림 확인 \(id)").waitForExistence(timeout: 75))
        attach("banner")
        XCTAssertFalse(banner("끝낸 일 \(id)").exists)
        app.activate()
        app.buttons["알림 확인 \(id) 완료"].tap()
    }

    @MainActor
    func test_미리_알림이_적은_시각보다_먼저_온다() {
        let app = XCUIApplication()
        app.launch()
        XCTAssertTrue(app.buttons["할 일 추가"].waitForExistence(timeout: 10))
        let id = Int.random(in: 1000...9999)
        app.buttons["할 일 추가"].tap()
        XCTAssertTrue(app.textFields["quickAddField"].waitForExistence(timeout: 5))
        app.typeText("3분 뒤 미리 확인 \(id) 2분 전 알림")
        let chip = app.buttons.matching(NSPredicate(format: "label CONTAINS '2분 전'")).firstMatch
        XCTAssertTrue(chip.waitForExistence(timeout: 5))
        attach("chip")
        app.typeText("\n")
        app.coordinate(withNormalizedOffset: CGVector(dx: 0.5, dy: 0.1)).tap()
        XCTAssertTrue(app.textFields["quickAddField"].waitForNonExistence(timeout: 5))
        XCUIDevice.shared.press(.home)
        let banner = XCUIApplication(bundleIdentifier: springboard).descendants(matching: .any)
            .matching(NSPredicate(format: "label CONTAINS %@ AND label CONTAINS '2분 뒤'", "미리 확인 \(id)")).firstMatch
        XCTAssertTrue(banner.waitForExistence(timeout: 75))
        attach("early-banner")
        app.activate()
        app.buttons["미리 확인 \(id) 완료"].tap()
    }

    @MainActor
    func test_매일_반복은_내일_다시_생기고_쓰던_글은_남는다() {
        let app = XCUIApplication()
        app.launchArguments = ["-sample"]
        app.launch()
        XCTAssertTrue(app.buttons["할 일 추가"].waitForExistence(timeout: 10))
        add("매일 물 마시기", in: app)
        app.buttons["물 마시기 완료"].tap()
        app.tabBars.buttons["예정"].tap()
        app.buttons["toggleMonth"].tap()
        let date = Calendar.current.date(byAdding: .day, value: 1, to: Date())!
        let parts = Calendar.current.dateComponents([.month, .day], from: date)
        app.buttons["day-\(parts.month!)-\(parts.day!)"].tapWhenStill()
        XCTAssertTrue(app.buttons["물 마시기 완료"].waitForExistence(timeout: 5))

        app.buttons["할 일 추가"].tap()
        XCTAssertTrue(app.textFields["quickAddField"].waitForExistence(timeout: 5))
        app.typeText("쓰다 만 글")
        app.coordinate(withNormalizedOffset: CGVector(dx: 0.5, dy: 0.1)).tap()
        XCTAssertTrue(app.textFields["quickAddField"].waitForNonExistence(timeout: 5))
        app.buttons["할 일 추가"].tap()
        XCTAssertTrue(app.staticTexts["제목: 쓰다 만 글"].waitForExistence(timeout: 5))
    }
}

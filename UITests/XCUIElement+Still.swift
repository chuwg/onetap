import XCTest

extension XCUIElement {
    /// 달력이 펼쳐지는 동안 누르면 지나가던 다른 날짜가 눌린다. 자리가 멈춘 뒤에 누른다.
    @MainActor
    func tapWhenStill() {
        var last = CGRect.null
        for _ in 0..<20 where frame != last {
            last = frame
            usleep(200_000)
        }
        tap()
    }
}

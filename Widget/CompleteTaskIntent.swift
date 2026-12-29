import AppIntents

/// 위젯의 동그라미를 누르면 앱을 열지 않고 끝낸다.
struct CompleteTaskIntent: AppIntent {
    static let title: LocalizedStringResource = "할 일 완료"
    static let isDiscoverable = false

    @Parameter(title: "할 일") var token: String

    init() {}
    init(token: String) { self.token = token }

    @MainActor
    func perform() async throws -> some IntentResult {
        let container = try Store.makeContainer()
        try Store.completeOutside(token, in: container)
        await Reminders(container: container, isEnabled: true).refresh(mayAsk: false)?.value
        return .result()
    }
}

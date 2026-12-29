import AppIntents

/// 앱을 열지 않고 말한 내용을 빠른 추가와 똑같이 읽어서 적는다.
struct AddTaskIntent: AppIntent {
    static let title: LocalizedStringResource = "할 일 추가"
    static let description = IntentDescription("“내일 7시 약 먹기”처럼 말하면 날짜와 시간을 나눠서 적습니다.")

    @Parameter(title: "할 일", requestValueDialog: "무엇을 적을까요?") var text: String
    @Dependency private var model: AppModel

    static var parameterSummary: some ParameterSummary { Summary("\(\.$text) 추가") }

    @MainActor
    func perform() async throws -> some IntentResult & ProvidesDialog {
        let result = QuickAddParser().parse(text, now: .now)
        guard !result.title.isEmpty else { throw $text.needsValueError("무엇을 할지도 말해 주세요") }
        guard await model.addOutside(result) else { return .result(dialog: "저장하지 못했어요") }
        guard let due = result.due else { return .result(dialog: "\(result.title), 언젠가에 적었어요") }
        let day = due.formatted(.dateTime.month().day().weekday(.wide))
        let time = result.hasTime ? " " + due.formatted(.dateTime.hour().minute()) : ""
        return .result(dialog: "\(result.title), \(day)\(time)에 적었어요")
    }
}

struct OpenQuickAddIntent: AppIntent {
    static let title: LocalizedStringResource = "할 일 적기 창 열기"
    static let openAppWhenRun = true

    @Dependency private var model: AppModel

    @MainActor
    func perform() async throws -> some IntentResult {
        model.openQuickAdd()
        return .result()
    }
}

struct OnetapShortcuts: AppShortcutsProvider {
    static var appShortcuts: [AppShortcut] {
        AppShortcut(
            intent: AddTaskIntent(),
            phrases: [
                "\(.applicationName)에 할 일 추가", "\(.applicationName) 할 일 추가", "\(.applicationName)에 할 일 적어 줘",
            ],
            shortTitle: "말로 추가", systemImageName: "mic"
        )
        AppShortcut(
            intent: OpenQuickAddIntent(),
            phrases: ["\(.applicationName) 적기", "\(.applicationName) 적기 창 열어 줘"],
            shortTitle: "할 일 적기", systemImageName: "plus"
        )
    }
}

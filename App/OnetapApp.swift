import SwiftData
import SwiftUI

@main
struct OnetapApp: App {
    private let container: ModelContainer

    /// 예시 데이터로 볼 때는 실제 알림을 예약하지 않는다.
    private static var isSample: Bool {
        #if DEBUG
        CommandLine.arguments.contains("-sample")
        #else
        false
        #endif
    }

    init() {
        do {
            #if DEBUG
            if Self.isSample {
                container = try SampleData.makeContainer()
                return
            }
            #endif
            container = try Store.makeContainer()
        } catch {
            fatalError("저장소를 열 수 없습니다: \(error)")
        }
    }

    var body: some Scene {
        WindowGroup {
            RootView(context: container.mainContext, sendsReminders: !Self.isSample)
        }
        .modelContainer(container)
    }
}

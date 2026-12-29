import SwiftData
import SwiftUI

@main
struct OnetapApp: App {
    private let container: ModelContainer

    init() {
        do {
            #if DEBUG
            if CommandLine.arguments.contains("-sample") {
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
            RootView(context: container.mainContext)
        }
        .modelContainer(container)
    }
}

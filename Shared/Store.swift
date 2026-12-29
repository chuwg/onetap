import Foundation
import SwiftData
import WidgetKit

enum Store {
    static let appGroup = "group.com.chuwg.onetap"
    static let cloudContainer = "iCloud.com.chuwg.onetap"

    /// 화면이 이미 읽어 둔 할 일에는 위젯·알림에서 바꾼 것이 저절로 반영되지 않는다. 켜져 있으면 앱이 다시 읽는다.
    static var wasChangedOutside: Bool {
        get { UserDefaults(suiteName: appGroup)?.bool(forKey: "wasChangedOutside") ?? false }
        set { UserDefaults(suiteName: appGroup)?.set(newValue, forKey: "wasChangedOutside") }
    }

    /// 앱 화면을 거치지 않고 끝낸다.
    static func completeOutside(_ token: String, in container: ModelContainer) throws {
        let context = ModelContext(container)
        let open = try context.fetch(FetchDescriptor<TaskItem>(predicate: #Predicate { $0.completedAt == nil }))
        guard let task = open.first(where: { $0.token == token }) else { return }
        _ = task.complete(in: context, now: .now)
        try context.save()
        wasChangedOutside = true
        WidgetCenter.shared.reloadAllTimelines()
    }

    /// iCloud와 맞추는 일은 앱만 한다. 위젯까지 하면 두 곳이 같은 저장소를 두고 다툰다.
    static func makeContainer(inMemory: Bool = false, syncs: Bool = false) throws -> ModelContainer {
        if !inMemory { try createStoreDirectory() }
        let schema = Schema([TaskItem.self, TaskList.self])
        let config = inMemory
            ? ModelConfiguration(schema: schema, isStoredInMemoryOnly: true, cloudKitDatabase: .none)
            : ModelConfiguration(
                schema: schema, groupContainer: .identifier(appGroup),
                cloudKitDatabase: syncs ? .private(cloudContainer) : .none
            )
        return try ModelContainer(for: schema, configurations: config)
    }

    // 새로 설치하면 App Group 안에 이 폴더가 없어 CoreData가 첫 실행 때 오류를 낸다.
    private static func createStoreDirectory() throws {
        guard let root = FileManager.default.containerURL(forSecurityApplicationGroupIdentifier: appGroup) else { return }
        try FileManager.default.createDirectory(
            at: root.appending(path: "Library/Application Support"),
            withIntermediateDirectories: true
        )
    }
}

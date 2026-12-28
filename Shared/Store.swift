import Foundation
import SwiftData

enum Store {
    static let appGroup = "group.com.chuwg.onetap"

    static func makeContainer(inMemory: Bool = false) throws -> ModelContainer {
        if !inMemory { try createStoreDirectory() }
        let schema = Schema([TaskItem.self, TaskList.self])
        let config = inMemory
            ? ModelConfiguration(schema: schema, isStoredInMemoryOnly: true, cloudKitDatabase: .none)
            : ModelConfiguration(schema: schema, groupContainer: .identifier(appGroup), cloudKitDatabase: .none)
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

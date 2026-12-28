import Foundation
import SwiftData
import Testing
@testable import onetap

@MainActor
struct StoreTests {
    @Test func 할일을_저장하고_다시_읽는다() throws {
        let container = try Store.makeContainer(inMemory: true)
        let context = ModelContext(container)
        let list = TaskList(name: "가족")
        context.insert(list)
        context.insert(TaskItem(title: "학교 서류", isImportant: true, list: list))
        try context.save()

        let saved = try ModelContext(container).fetch(FetchDescriptor<TaskItem>())
        #expect(saved.count == 1)
        #expect(saved.first?.title == "학교 서류")
        #expect(saved.first?.list?.name == "가족")
    }

    @Test func 앱그룹_저장소가_열린다() throws {
        #expect(FileManager.default.containerURL(forSecurityApplicationGroupIdentifier: Store.appGroup) != nil)
        _ = try Store.makeContainer()
    }
}

import Foundation
import SwiftData

// 2차에 CloudKit 동기화를 켤 수 있도록 모든 속성에 기본값을 두고,
// 관계는 옵셔널로, 고유 제약은 쓰지 않는다.

@Model
final class TaskItem {
    var title: String = ""
    var due: Date?
    var hasTime: Bool = false
    var isImportant: Bool = false
    var completedAt: Date?
    var createdAt: Date = Date.now
    var list: TaskList?

    init(title: String, due: Date? = nil, hasTime: Bool = false, isImportant: Bool = false, list: TaskList? = nil) {
        self.title = title
        self.due = due
        self.hasTime = hasTime
        self.isImportant = isImportant
        self.list = list
    }
}

@Model
final class TaskList {
    var name: String = ""
    var order: Int = 0
    @Relationship(deleteRule: .nullify, inverse: \TaskItem.list)
    var items: [TaskItem]? = []

    init(name: String, order: Int = 0) {
        self.name = name
        self.order = order
    }
}

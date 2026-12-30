import Foundation
import SwiftData

// 2차에 CloudKit 동기화를 켤 수 있도록 모든 속성에 기본값을 두고,
// 관계는 옵셔널로, 고유 제약은 쓰지 않는다.

@Model
final class TaskItem {
    var title: String = ""
    var note: String = ""
    var due: Date?
    var hasTime: Bool = false
    var isImportant: Bool = false
    var completedAt: Date?
    var createdAt: Date = Date.now
    var list: TaskList?
    private var repeatRaw: String?
    /// 반복의 기준 날. 이번 차례만 다른 날로 미뤘을 때 원래 날을 기억한다.
    var repeatAnchor: Date?
    /// 몇 분 먼저 한 번 더 알릴지. 비어 있으면 적은 시각에만 알린다.
    var earlyMinutes: Int?

    var repeatRule: RepeatRule? {
        get { repeatRaw.flatMap(RepeatRule.init) }
        set { repeatRaw = newValue?.rawValue }
    }

    init(title: String, due: Date? = nil, hasTime: Bool = false, isImportant: Bool = false, list: TaskList? = nil, repeatRule: RepeatRule? = nil) {
        self.title = title
        self.due = due
        self.hasTime = hasTime
        self.isImportant = isImportant
        self.list = list
        self.repeatRaw = repeatRule?.rawValue
    }

    /// 삭제를 되돌릴 때 다시 넣을 사본. 목록은 저장소에 넣은 뒤에 연결해야 해서 뺀다.
    func copy() -> TaskItem {
        let copy = TaskItem(title: title, due: due, hasTime: hasTime, isImportant: isImportant, repeatRule: repeatRule)
        copy.note = note
        copy.completedAt = completedAt
        copy.createdAt = createdAt
        copy.repeatAnchor = repeatAnchor
        copy.earlyMinutes = earlyMinutes
        return copy
    }
}

@Model
final class TaskList {
    var name: String = ""
    var order: Int = 0
    var colorIndex: Int = 0
    @Relationship(deleteRule: .nullify, inverse: \TaskItem.list)
    var items: [TaskItem]? = []

    init(name: String, order: Int = 0, colorIndex: Int = 0) {
        self.name = name
        self.order = order
        self.colorIndex = colorIndex
    }
}

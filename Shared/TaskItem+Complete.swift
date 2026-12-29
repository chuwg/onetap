import Foundation
import SwiftData

extension TaskItem {
    /// 앱 밖(위젯, 알림)에서 할 일을 가리키는 이름
    var token: String {
        let encoder = JSONEncoder()
        encoder.outputFormatting = .sortedKeys
        return (try? encoder.encode(persistentModelID))?.base64EncodedString() ?? "\(persistentModelID.hashValue)"
    }

    /// 끝낸 것으로 바꾸고, 반복이면 다음 차례를 만들어 돌려준다. 저장은 부른 쪽이 한다.
    func complete(in context: ModelContext, now: Date, clock: DayClock = DayClock()) -> TaskItem? {
        var next: TaskItem?
        if let due = nextDue(after: now, clock: clock) {
            let copy = copy()
            copy.due = due
            copy.repeatAnchor = nil
            context.insert(copy)
            copy.list = list
            next = copy
            // 반복은 다음 차례가 이어받는다. 끝낸 것을 나중에 다시 열어도 반복이 둘로 늘지 않는다.
            repeatRule = nil
        }
        completedAt = now
        return next
    }
}

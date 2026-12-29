import CoreTransferable
import SwiftData

/// 끌어서 옮길 때 건네는 할 일의 식별자
struct TaskReference: Codable, Transferable {
    let id: PersistentIdentifier

    @MainActor
    init(_ task: TaskItem) { id = task.persistentModelID }

    static var transferRepresentation: some TransferRepresentation {
        CodableRepresentation(contentType: .json)
    }
}

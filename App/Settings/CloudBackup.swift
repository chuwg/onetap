import CloudKit
import CoreData
import Observation

/// iCloud 백업이 되고 있는지 보여 주기 위한 상태. 실제 백업은 SwiftData가 한다.
@MainActor
@Observable
final class CloudBackup {
    private(set) var hasAccount: Bool?
    private(set) var lastBackup: Date?
    private(set) var hasFailed = false

    private let isEnabled: Bool
    private static let lastBackupKey = "lastBackup"

    init(isEnabled: Bool, onImport: @escaping @MainActor () -> Void) {
        self.isEnabled = isEnabled
        guard isEnabled else { return }
        lastBackup = UserDefaults.standard.object(forKey: Self.lastBackupKey) as? Date
        NotificationCenter.default.addObserver(
            forName: NSPersistentCloudKitContainer.eventChangedNotification, object: nil, queue: .main
        ) { [weak self] notification in
            let key = NSPersistentCloudKitContainer.eventNotificationUserInfoKey
            guard let event = notification.userInfo?[key] as? NSPersistentCloudKitContainer.Event,
                  let end = event.endDate else { return }
            let (type, succeeded) = (event.type, event.succeeded)
            MainActor.assumeIsolated {
                self?.record(type, succeeded: succeeded, at: end)
                if type == .import, succeeded { onImport() }
            }
        }
    }

    func checkAccount() async {
        guard isEnabled else { return }
        hasAccount = (try? await CKContainer(identifier: Store.cloudContainer).accountStatus()) == .available
    }

    private func record(_ type: NSPersistentCloudKitContainer.EventType, succeeded: Bool, at date: Date) {
        hasFailed = !succeeded
        guard type == .export, succeeded else { return }
        lastBackup = date
        UserDefaults.standard.set(date, forKey: Self.lastBackupKey)
    }
}

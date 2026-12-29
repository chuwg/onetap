import Observation
import SwiftData
@preconcurrency import UserNotifications

/// 저장된 할 일과 예약된 알림을 늘 같게 맞춘다.
@MainActor
@Observable
final class Reminders {
    private(set) var isDenied = false

    private let context: ModelContext
    private let isEnabled: Bool
    private let presenter = ForegroundPresenter()
    private var running: Task<Void, Never>?

    init(context: ModelContext, isEnabled: Bool) {
        self.context = context
        self.isEnabled = isEnabled
        if isEnabled { UNUserNotificationCenter.current().delegate = presenter }
    }

    /// mayAsk는 사용자가 방금 무언가를 저장했을 때만 켠다. 앱을 켜자마자 권한을 묻지 않기 위해서다.
    func refresh(mayAsk: Bool) {
        guard isEnabled else { return }
        let descriptor = FetchDescriptor<TaskItem>(predicate: #Predicate { $0.completedAt == nil && $0.hasTime })
        guard let tasks = try? context.fetch(descriptor) else { return }
        let plans = ReminderPlan.make(for: tasks, now: .now)
        let openIDs = Set(tasks.map(ReminderPlan.id))
        // 빠르게 여러 번 저장해도 예약이 뒤섞이지 않게 차례로 처리한다.
        let previous = running
        running = Task {
            await previous?.value
            await apply(plans, openIDs: openIDs, mayAsk: mayAsk)
        }
    }

    private func apply(_ plans: [ReminderPlan], openIDs: Set<String>, mayAsk: Bool) async {
        let center = UNUserNotificationCenter.current()
        var status = await center.notificationSettings().authorizationStatus
        if status == .notDetermined, mayAsk, !plans.isEmpty {
            _ = try? await center.requestAuthorization(options: [.alert, .sound])
            status = await center.notificationSettings().authorizationStatus
        }
        isDenied = status == .denied

        let stale = await center.deliveredNotifications().map(\.request.identifier).filter { id in
            !openIDs.contains(String(id.prefix { $0 != "#" }))
        }
        center.removeDeliveredNotifications(withIdentifiers: stale)
        center.removeAllPendingNotificationRequests()
        guard status == .authorized || status == .provisional else { return }
        for plan in plans {
            let content = UNMutableNotificationContent()
            content.title = plan.title
            content.body = "지금 할 시간이에요"
            content.sound = .default
            let parts = Calendar.current.dateComponents([.year, .month, .day, .hour, .minute, .second], from: plan.date)
            let trigger = UNCalendarNotificationTrigger(dateMatching: parts, repeats: false)
            try? await center.add(UNNotificationRequest(identifier: plan.id, content: content, trigger: trigger))
        }
    }
}

/// 앱을 보고 있을 때도 알림을 띄운다.
private final class ForegroundPresenter: NSObject, UNUserNotificationCenterDelegate {
    func userNotificationCenter(
        _ center: UNUserNotificationCenter, willPresent notification: UNNotification
    ) async -> UNNotificationPresentationOptions {
        [.banner, .list, .sound]
    }
}

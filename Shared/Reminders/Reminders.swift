import Observation
import SwiftData
@preconcurrency import UserNotifications

/// 저장된 할 일과 예약된 알림을 늘 같게 맞춘다.
@MainActor
@Observable
final class Reminders {
    enum Action: String {
        case complete, snooze
    }

    private static let category = "task"
    private static let snoozeSuffix = "#snooze"

    private(set) var isDenied = false

    private let container: ModelContainer
    private let isEnabled: Bool
    private var responder: Responder?
    private var running: Task<Void, Never>?

    init(container: ModelContainer, isEnabled: Bool) {
        self.container = container
        self.isEnabled = isEnabled
    }

    /// 알림의 "완료"·"10분 뒤 다시"를 받는다. 앱이 꺼져 있어도 불리도록 앱이 시작될 때 바로 부른다.
    func startHandlingActions(onComplete: @escaping () -> Void) {
        guard isEnabled else { return }
        let responder = Responder { [weak self] action, request in
            await self?.handle(action, request)
            if action == .complete { onComplete() }
        }
        self.responder = responder
        let center = UNUserNotificationCenter.current()
        center.delegate = responder
        center.setNotificationCategories([UNNotificationCategory(
            identifier: Self.category,
            actions: [
                UNNotificationAction(identifier: Action.complete.rawValue, title: "완료"),
                UNNotificationAction(identifier: Action.snooze.rawValue, title: "10분 뒤 다시"),
            ],
            intentIdentifiers: []
        )])
    }

    /// mayAsk는 사용자가 방금 무언가를 저장했을 때만 켠다. 앱을 켜자마자 권한을 묻지 않기 위해서다.
    @discardableResult
    func refresh(mayAsk: Bool) -> Task<Void, Never>? {
        guard isEnabled else { return nil }
        let descriptor = FetchDescriptor<TaskItem>(predicate: #Predicate { $0.completedAt == nil && $0.hasTime })
        guard let tasks = try? ModelContext(container).fetch(descriptor) else { return nil }
        let plans = ReminderPlan.make(for: tasks, now: .now)
        let openTokens = Set(tasks.map(\.token))
        // 빠르게 여러 번 저장해도 예약이 뒤섞이지 않게 차례로 처리한다.
        let previous = running
        running = Task {
            await previous?.value
            await apply(plans, openTokens: openTokens, mayAsk: mayAsk)
        }
        return running
    }

    private func handle(_ action: Action, _ request: UNNotificationRequest) async {
        let token = Self.token(of: request.identifier)
        switch action {
        case .complete:
            try? Store.completeOutside(token, in: container)
            await refresh(mayAsk: false)?.value
        case .snooze:
            // 미리 온 알림의 "10분 뒤"는 다시 울릴 때는 틀린 말이 된다.
            let content = request.content.mutableCopy() as! UNMutableNotificationContent
            content.body = "다시 알려 드려요"
            let trigger = UNTimeIntervalNotificationTrigger(timeInterval: 600, repeats: false)
            try? await UNUserNotificationCenter.current().add(
                UNNotificationRequest(identifier: token + Self.snoozeSuffix, content: content, trigger: trigger)
            )
        }
    }

    private func apply(_ plans: [ReminderPlan], openTokens: Set<String>, mayAsk: Bool) async {
        let center = UNUserNotificationCenter.current()
        var status = await center.notificationSettings().authorizationStatus
        if status == .notDetermined, mayAsk, !plans.isEmpty {
            _ = try? await center.requestAuthorization(options: [.alert, .sound])
            status = await center.notificationSettings().authorizationStatus
        }
        isDenied = status == .denied

        let isOpen = { (id: String) in openTokens.contains(Self.token(of: id)) }
        let delivered = await center.deliveredNotifications().map(\.request.identifier)
        center.removeDeliveredNotifications(withIdentifiers: delivered.filter { !isOpen($0) })
        let pending = await center.pendingNotificationRequests().map(\.identifier)
        center.removePendingNotificationRequests(
            withIdentifiers: pending.filter { !$0.hasSuffix(Self.snoozeSuffix) || !isOpen($0) }
        )
        guard status == .authorized || status == .provisional else { return }
        for plan in plans {
            let content = UNMutableNotificationContent()
            content.title = plan.title
            content.body = plan.body
            content.sound = .default
            content.categoryIdentifier = Self.category
            let parts = Calendar.current.dateComponents([.year, .month, .day, .hour, .minute, .second], from: plan.date)
            let trigger = UNCalendarNotificationTrigger(dateMatching: parts, repeats: false)
            try? await center.add(UNNotificationRequest(identifier: plan.id, content: content, trigger: trigger))
        }
    }

    private nonisolated static func token(of id: String) -> String {
        String(id.prefix { $0 != "#" })
    }
}

private final class Responder: NSObject, UNUserNotificationCenterDelegate {
    private let onAction: @MainActor @Sendable (Reminders.Action, UNNotificationRequest) async -> Void

    init(onAction: @escaping @MainActor @Sendable (Reminders.Action, UNNotificationRequest) async -> Void) {
        self.onAction = onAction
    }

    /// 앱을 보고 있을 때도 알림을 띄운다.
    func userNotificationCenter(
        _ center: UNUserNotificationCenter, willPresent notification: UNNotification,
        withCompletionHandler completionHandler: @escaping (UNNotificationPresentationOptions) -> Void
    ) {
        completionHandler([.banner, .list, .sound])
    }

    func userNotificationCenter(
        _ center: UNUserNotificationCenter, didReceive response: UNNotificationResponse,
        withCompletionHandler completionHandler: @escaping () -> Void
    ) {
        guard let action = Reminders.Action(rawValue: response.actionIdentifier) else { return completionHandler() }
        let request = response.notification.request
        // 끝났다고 메인 스레드에서 알려야 한다. 그 전에 알리면 iOS가 앱을 재워 저장이 끊길 수 있다.
        nonisolated(unsafe) let finish = completionHandler
        Task { @MainActor [onAction] in
            await onAction(action, request)
            finish()
        }
    }
}

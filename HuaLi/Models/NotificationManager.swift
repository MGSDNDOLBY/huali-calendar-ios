import Foundation
import UserNotifications

// MARK: - 本地通知调度（纯本地 UNUserNotificationCenter，不涉及系统日历）

final class NotificationDelegate: NSObject, UNUserNotificationCenterDelegate {
    func userNotificationCenter(_ center: UNUserNotificationCenter,
                                willPresent notification: UNNotification,
                                withCompletionHandler completionHandler: @escaping (UNNotificationPresentationOptions) -> Void) {
        completionHandler([.banner, .list, .sound])
    }
}

final class NotificationManager {
    static let shared = NotificationManager()

    private let center = UNUserNotificationCenter.current()
    private let delegate = NotificationDelegate()
    private let idPrefix = "huali.event."

    private init() {}

    /// App 启动时调用，接管前台通知展示
    func configure() {
        center.delegate = delegate
    }

    func requestAuthorization(_ completion: ((Bool) -> Void)? = nil) {
        center.requestAuthorization(options: [.alert, .sound, .badge]) { granted, _ in
            DispatchQueue.main.async { completion?(granted) }
        }
    }

    func authorizationStatus(_ completion: @escaping (UNAuthorizationStatus) -> Void) {
        center.getNotificationSettings { settings in
            DispatchQueue.main.async { completion(settings.authorizationStatus) }
        }
    }

    /// 按当前记事列表重建全部提醒
    func sync(_ events: [CalendarEvent]) {
        center.getPendingNotificationRequests { [weak self] pending in
            guard let self = self else { return }
            let oldIds = pending.map { $0.identifier }.filter { $0.hasPrefix(self.idPrefix) }
            if !oldIds.isEmpty {
                self.center.removePendingNotificationRequests(withIdentifiers: oldIds)
            }

            let now = Date()
            let upcoming: [(CalendarEvent, Date)] = events
                .filter { $0.remind }
                .compactMap { (ev: CalendarEvent) -> (CalendarEvent, Date)? in
                    guard let date = ev.fireDate, date > now else { return nil }
                    return (ev, date)
                }
                .sorted { $0.1 < $1.1 }

            // iOS 待发通知上限 64 条，按时间优先保留最近 60 条
            for (ev, fireDate) in upcoming.prefix(60) {
                let content = UNMutableNotificationContent()
                content.title = ev.title
                content.body = self.bodyText(for: ev)
                content.sound = .default
                content.threadIdentifier = "huali.events"
                let trigger = UNTimeIntervalNotificationTrigger(timeInterval: max(1, fireDate.timeIntervalSinceNow), repeats: false)
                let request = UNNotificationRequest(identifier: self.idPrefix + ev.id.uuidString, content: content, trigger: trigger)
                self.center.add(request, withCompletionHandler: nil)
            }
        }
    }

    private func bodyText(for ev: CalendarEvent) -> String {
        var parts: [String] = []
        if ev.hour != nil {
            parts.append("\(ev.ymd) \(ev.timeText)")
        } else {
            parts.append("\(ev.ymd) 全天")
        }
        let note = ev.note.trimmingCharacters(in: .whitespacesAndNewlines)
        if !note.isEmpty { parts.append(note) }
        return parts.joined(separator: " · ")
    }
}

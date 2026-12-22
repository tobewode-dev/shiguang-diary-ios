import Foundation
import UserNotifications

enum NotificationManager {
    private static let reminderIdentifier = "shiguang.daily.reminder"

    static func scheduleDailyReminder(enabled: Bool, hour: Int, minute: Int, completion: @escaping (Bool, String?) -> Void) {
        let center = UNUserNotificationCenter.current()
        center.removePendingNotificationRequests(withIdentifiers: [reminderIdentifier])

        guard enabled else {
            completion(true, nil)
            return
        }

        center.requestAuthorization(options: [.alert, .sound, .badge]) { granted, error in
            DispatchQueue.main.async {
                if !granted {
                    completion(false, error?.localizedDescription ?? "请在系统设置中开启通知权限")
                    return
                }

                let content = UNMutableNotificationContent()
                content.title = "✨ 今日拾光时间"
                content.body = "花两分钟写下今天的小确幸或此刻心情，留住正在发生的生活。"
                content.sound = .default

                var components = DateComponents()
                components.hour = hour
                components.minute = minute

                let trigger = UNCalendarNotificationTrigger(dateMatching: components, repeats: true)
                let request = UNNotificationRequest(identifier: reminderIdentifier, content: content, trigger: trigger)
                center.add(request) { err in
                    DispatchQueue.main.async {
                        completion(err == nil, err?.localizedDescription)
                    }
                }
            }
        }
    }
}

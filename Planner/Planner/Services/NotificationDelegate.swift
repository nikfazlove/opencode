import Foundation
import UserNotifications

final class NotificationDelegate: NSObject, UNUserNotificationCenterDelegate {
    static let shared = NotificationDelegate()

    // Показывать баннер и при активном приложении.
    func userNotificationCenter(_ center: UNUserNotificationCenter,
                                willPresent notification: UNNotification,
                                withCompletionHandler completionHandler: @escaping (UNNotificationPresentationOptions) -> Void) {
        completionHandler([.banner, .sound])
    }

    // Обработка нажатия на уведомление.
    func userNotificationCenter(_ center: UNUserNotificationCenter,
                                didReceive response: UNNotificationResponse,
                                withCompletionHandler completionHandler: @escaping () -> Void) {
        let id = response.notification.request.identifier
        Task { @MainActor in
            let router = AppRouter.shared
            switch id {
            case "morning":
                router.pendingChatPrompt = "morning"
                router.selectedTab = 1
            case "evening":
                router.pendingChatPrompt = "evening"
                router.selectedTab = 1
            default:
                // Напоминание о событии — открываем календарь.
                router.selectedTab = 0
            }
        }
        completionHandler()
    }
}

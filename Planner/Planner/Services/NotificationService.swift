import Foundation
import UserNotifications
import SwiftData

enum NotificationService {
    static func requestAuthorization() async -> Bool {
        let center = UNUserNotificationCenter.current()
        return (try? await center.requestAuthorization(options: [.alert, .sound, .badge])) ?? false
    }

    /// Пересобирает все запланированные уведомления под текущие события и настройки.
    static func reschedule(events: [EventItem],
                           notifEnabled: Bool,
                           reminderMinutes: Int,
                           morningEnabled: Bool,
                           morningMinutes: Int,
                           eveningEnabled: Bool,
                           eveningMinutes: Int) async {
        let center = UNUserNotificationCenter.current()
        center.removeAllPendingNotificationRequests()
        guard notifEnabled else {
            NSLog("NOTIFDBG disabled (cleared)")
            return
        }

        var scheduled = 0
        let now = Date()
        let cal = Calendar.current

        func add(_ content: UNMutableNotificationContent, id: String, at fire: Date) async {
            let comps = cal.dateComponents([.year, .month, .day, .hour, .minute], from: fire)
            let trigger = UNCalendarNotificationTrigger(dateMatching: comps, repeats: false)
            let req = UNNotificationRequest(identifier: id, content: content, trigger: trigger)
            if (try? await center.add(req)) != nil { scheduled += 1 }
        }

        // Напоминания о событиях
        for e in events where e.startDate > now {
            let fire = e.startDate.addingTimeInterval(Double(-reminderMinutes * 60))
            guard fire > now else { continue }
            let content = UNMutableNotificationContent()
            content.title = e.title
            let cat = e.category.map { " · \($0.name)" } ?? ""
            content.body = "Начало в \(timeString(e.startDate))\(cat)"
            content.sound = .default
            await add(content, id: "evt-\(Int(e.startDate.timeIntervalSince1970))-\(e.title.hashValue)", at: fire)
        }

        // Утренний брифинг
        if morningEnabled,
           let fire = nextOccurrence(hour: morningMinutes / 60, minute: morningMinutes % 60, after: now) {
            let content = UNMutableNotificationContent()
            content.title = "Доброе утро ☀️"
            content.body = briefingBody(for: fire, events: events)
            content.sound = .default
            await add(content, id: "morning", at: fire)
        }

        // Вечерняя рефлексия
        if eveningEnabled,
           let fire = nextOccurrence(hour: eveningMinutes / 60, minute: eveningMinutes % 60, after: now) {
            let content = UNMutableNotificationContent()
            content.title = "Итоги дня"
            content.body = "Что удалось закрыть? Загляните в чат — подведём итоги и спланируем завтра."
            content.sound = .default
            await add(content, id: "evening", at: fire)
        }

        NSLog("NOTIFDBG scheduled=%d", scheduled)
    }

    // MARK: - Помощники

    /// Читает настройки из UserDefaults и пересобирает расписание.
    static func rescheduleFromDefaults(events: [EventItem]) async {
        let d = UserDefaults.standard
        await reschedule(
            events: events,
            notifEnabled: d.object(forKey: "notifEnabled") as? Bool ?? false,
            reminderMinutes: d.object(forKey: "reminderMinutes") as? Int ?? 10,
            morningEnabled: d.object(forKey: "morningEnabled") as? Bool ?? true,
            morningMinutes: d.object(forKey: "morningMinutes") as? Int ?? (8 * 60 + 30),
            eveningEnabled: d.object(forKey: "eveningEnabled") as? Bool ?? true,
            eveningMinutes: d.object(forKey: "eveningMinutes") as? Int ?? (21 * 60)
        )
    }

    private static func briefingBody(for date: Date, events: [EventItem]) -> String {
        let cal = Calendar.current
        let dayStart = cal.startOfDay(for: date)
        let dayEnd = cal.date(byAdding: .day, value: 1, to: dayStart) ?? date
        let dayEvents = events
            .filter { $0.startDate < dayEnd && $0.endDate > dayStart }
            .sorted { $0.startDate < $1.startDate }

        guard !dayEvents.isEmpty else {
            return "Сегодня событий нет. Хорошее время для чтения или задач из списка."
        }
        let first = dayEvents.prefix(3).map { "\(timeString($0.startDate)) \($0.title)" }.joined(separator: "; ")
        let more = dayEvents.count > 3 ? " и ещё \(dayEvents.count - 3)" : ""
        return "Сегодня \(dayEvents.count) событий: \(first)\(more). И не забудьте решить про еду."
    }

    private static func nextOccurrence(hour: Int, minute: Int, after now: Date) -> Date? {
        let cal = Calendar.current
        var comps = cal.dateComponents([.year, .month, .day], from: now)
        comps.hour = hour
        comps.minute = minute
        comps.second = 0
        guard var date = cal.date(from: comps) else { return nil }
        if date <= now {
            date = cal.date(byAdding: .day, value: 1, to: date) ?? date
        }
        return date
    }

    private static func timeString(_ date: Date) -> String {
        let df = DateFormatter()
        df.dateFormat = "HH:mm"
        return df.string(from: date)
    }
}

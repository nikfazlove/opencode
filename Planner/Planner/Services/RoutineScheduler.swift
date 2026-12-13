import Foundation
import SwiftData

enum RoutineScheduler {
    /// Разбирает "weekly:1,3,5" в дни недели (1 = Пн … 7 = Вс).
    static func weekdays(from recurrence: String) -> [Int] {
        let parts = recurrence.split(separator: ":")
        guard parts.count == 2 else { return [] }
        return parts[1].split(separator: ",").compactMap { Int($0) }
    }

    static func recurrence(from days: Set<Int>) -> String {
        "weekly:" + days.sorted().map(String.init).joined(separator: ",")
    }

    /// Раскладывает рутину на неделю: для каждого нужного дня ищет свободный слот
    /// в её окне и создаёт событие. Возвращает число созданных событий.
    @MainActor
    @discardableResult
    static func apply(routine: Routine, weekStart: Date, context: ModelContext) -> Int {
        let days = weekdays(from: routine.recurrence)
        guard !days.isEmpty else { return 0 }

        var working = (try? context.fetch(FetchDescriptor<EventItem>())) ?? []
        var created = 0
        let cal = Calendar.current

        for weekday in days {
            guard let day = cal.date(byAdding: .day, value: weekday - 1, to: weekStart) else { continue }
            let winStart = cal.date(bySettingHour: routine.windowStartMinutes / 60,
                                    minute: routine.windowStartMinutes % 60, second: 0, of: day) ?? day
            var winEnd = cal.date(bySettingHour: routine.windowEndMinutes / 60,
                                  minute: routine.windowEndMinutes % 60, second: 0, of: day) ?? day
            if winEnd <= winStart { winEnd = winStart.addingTimeInterval(4 * 3600) }

            let slots = SchedulingEngine.freeSlots(events: working, from: winStart, to: winEnd,
                                                   durationMinutes: routine.durationMinutes, bufferMinutes: 10)
            guard let slot = slots.first else { continue }

            let event = EventItem(title: routine.title,
                                  startDate: slot.start,
                                  endDate: slot.start.addingTimeInterval(Double(routine.durationMinutes * 60)),
                                  category: routine.category,
                                  source: .agent)
            context.insert(event)
            working.append(event)
            created += 1
        }
        try? context.save()
        return created
    }
}

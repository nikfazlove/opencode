import Foundation

struct TimeSlot {
    let start: Date
    let end: Date
}

enum SchedulingEngine {
    /// Ищет свободные окна длительностью не меньше durationMinutes в диапазоне [from, to],
    /// в пределах дневного окна [dayStartHour, dayEndHour]. Буфер добавляется вокруг событий.
    static func freeSlots(events: [EventItem],
                          from: Date,
                          to: Date,
                          durationMinutes: Int,
                          dayStartHour: Int = 7,
                          dayEndHour: Int = 23,
                          bufferMinutes: Int = 0) -> [TimeSlot] {
        let cal = Calendar.current
        var slots: [TimeSlot] = []
        let buffer = TimeInterval(bufferMinutes * 60)
        var day = cal.startOfDay(for: from)
        let lastDay = cal.startOfDay(for: to)

        while day <= lastDay {
            let dayStart = cal.date(bySettingHour: dayStartHour, minute: 0, second: 0, of: day) ?? day
            let dayEnd = cal.date(bySettingHour: dayEndHour, minute: 0, second: 0, of: day) ?? day
            let rangeStart = max(dayStart, from)
            let rangeEnd = min(dayEnd, to)

            let dayEvents = events
                .filter { $0.startDate < dayEnd && $0.endDate > dayStart }
                .sorted { $0.startDate < $1.startDate }

            var cursor = rangeStart
            for e in dayEvents {
                let es = max(e.startDate.addingTimeInterval(-buffer), dayStart)
                if es > cursor {
                    let gapEnd = min(es, rangeEnd)
                    if gapEnd.timeIntervalSince(cursor) >= Double(durationMinutes * 60) {
                        slots.append(TimeSlot(start: cursor, end: gapEnd))
                    }
                }
                cursor = max(cursor, min(e.endDate.addingTimeInterval(buffer), dayEnd))
            }
            if rangeEnd > cursor && rangeEnd.timeIntervalSince(cursor) >= Double(durationMinutes * 60) {
                slots.append(TimeSlot(start: cursor, end: rangeEnd))
            }

            guard let next = cal.date(byAdding: .day, value: 1, to: day) else { break }
            day = next
        }
        return slots
    }
}

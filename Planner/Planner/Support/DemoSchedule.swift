import Foundation
import SwiftData

/// Генерация демо-расписания на основе реальных рутин (для наглядности на этапе 1).
enum DemoSchedule {
    static func generate(context: ModelContext, categories: [Category], weekStart: Date, isSprintWeek: Bool) {
        let byName = Dictionary(uniqueKeysWithValues: categories.map { ($0.name, $0) })
        func cat(_ name: String) -> Category? { byName[name] }

        func event(_ title: String, _ category: String,
                   day: Date, startH: Int, startM: Int, endH: Int, endM: Int) {
            let start = Calendar.current.date(bySettingHour: startH, minute: startM, second: 0, of: day) ?? day
            let end = Calendar.current.date(bySettingHour: endH, minute: endM, second: 0, of: day) ?? day
            context.insert(EventItem(title: title, startDate: start, endDate: end,
                                     category: cat(category), source: .agent))
        }

        let weekdays = (0..<7).map { Calendar.current.date(byAdding: .day, value: $0, to: weekStart) ?? weekStart }
        let mon = weekdays[0], tue = weekdays[1], wed = weekdays[2]
        let thu = weekdays[3], fri = weekdays[4], sat = weekdays[5]
        let workdays = [mon, tue, wed, thu, fri]

        // Работа №1 — X5
        for d in workdays {
            event("Дейлик X5", "Работа №1", day: d, startH: 9, startM: 30, endH: 10, endM: 0)
        }
        event("Встреча команды X5", "Работа №1", day: tue, startH: 15, startM: 0, endH: 16, endM: 0)
        event("Встреча команды X5", "Работа №1", day: thu, startH: 15, startM: 0, endH: 16, endM: 0)

        // Работа №2 — Альфа
        event("Дейлик Альфа", "Работа №2", day: mon, startH: 10, startM: 30, endH: 10, endM: 45)
        event("Дейлик Альфа", "Работа №2", day: thu, startH: 10, startM: 30, endH: 10, endM: 45)
        event("PBR Альфа", "Работа №2", day: thu, startH: 11, startM: 0, endH: 12, endM: 0)

        // Работа №3 — МКК
        for d in workdays {
            event("Дейлик МКК", "Работа №3", day: d, startH: 10, startM: 0, endH: 10, endM: 30)
            event("Отчётность МКК", "Работа №3", day: d, startH: 14, startM: 0, endH: 15, endM: 0)
        }

        // Спорт и личное
        event("Зал", "Зал", day: mon, startH: 18, startM: 30, endH: 19, endM: 45)
        event("Зал", "Зал", day: wed, startH: 18, startM: 30, endH: 19, endM: 45)
        event("Теннис", "Теннис", day: sat, startH: 13, startM: 0, endH: 15, endM: 0)
        event("Китайский (жена)", "Жена", day: mon, startH: 18, startM: 15, endH: 19, endM: 15)
        event("Пилатес (жена)", "Жена", day: tue, startH: 19, startM: 0, endH: 20, endM: 0)

        // Спринт-неделя
        if isSprintWeek {
            event("Планирование спринта X5", "Работа №1", day: mon, startH: 10, startM: 0, endH: 11, endM: 30)
            event("Планирование спринта Альфа", "Работа №2", day: mon, startH: 12, startM: 0, endH: 13, endM: 0)
            event("Обзор спринта Альфа", "Работа №2", day: fri, startH: 12, startM: 0, endH: 14, endM: 0)
            event("Ретро X5", "Работа №1", day: fri, startH: 14, startM: 0, endH: 15, endM: 0)
            event("Ретро Альфа", "Работа №2", day: fri, startH: 15, startM: 30, endH: 16, endM: 30)
        }
    }
}

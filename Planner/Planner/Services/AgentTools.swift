import Foundation
import SwiftData

/// Определения инструментов (function calling) и их исполнение над SwiftData.
enum AgentTools {

    // MARK: - Схемы

    static var definitions: [DSTool] {
        [
            tool("list_events", "Вернуть события за период.",
                 parameters: params([
                    "from": prop("string", "Начало периода, формат yyyy-MM-dd HH:mm"),
                    "to": prop("string", "Конец периода, формат yyyy-MM-dd HH:mm")
                 ], required: ["from", "to"])),

            tool("create_event", "Создать событие в календаре.",
                 parameters: params([
                    "title": prop("string", "Название события"),
                    "start": prop("string", "Начало, yyyy-MM-dd HH:mm"),
                    "end": prop("string", "Конец, yyyy-MM-dd HH:mm"),
                    "category": prop("string", "Категория, например: Работа №1, Работа №2, Работа №3, Зал, Теннис, Дом, Чтение, Жена, Личное"),
                    "note": prop("string", "Заметка или ссылка")
                 ], required: ["title", "start", "end"])),

            tool("delete_event", "Удалить событие из календаря по названию. Если подходят несколько — уточнить время через параметр start.",
                 parameters: params([
                    "title": prop("string", "Название события (как в list_events)"),
                    "start": prop("string", "Начало события для уточнения, yyyy-MM-dd HH:mm (необязательно)")
                 ], required: ["title"])),

            tool("find_free_slots", "Найти свободные окна для дела заданной длительности.",
                 parameters: params([
                    "from": prop("string", "Начало поиска, yyyy-MM-dd HH:mm"),
                    "to": prop("string", "Конец поиска, yyyy-MM-dd HH:mm"),
                    "duration_minutes": .object([
                        "type": .string("integer"),
                        "description": .string("Длительность дела в минутах")
                    ])
                 ], required: ["from", "to", "duration_minutes"])),

            tool("get_week_summary", "Список событий на неделю для обзора загрузки.",
                 parameters: params([
                    "week_start": prop("string", "Понедельник недели, yyyy-MM-dd")
                 ], required: ["week_start"])),

            tool("list_tasks", "Список задач пользователя.",
                 parameters: params([
                    "status": prop("string", "Фильтр: inbox / scheduled / done (необязательно)")
                 ], required: [])),

            tool("create_task", "Добавить задачу во входящие.",
                 parameters: params([
                    "title": prop("string", "Название задачи"),
                    "note": prop("string", "Заметка"),
                    "category": prop("string", "Категория"),
                    "due": prop("string", "Дедлайн, yyyy-MM-dd HH:mm"),
                    "effort": .object([
                        "type": .string("string"),
                        "enum": .array([.string("small"), .string("medium"), .string("large")])
                    ]),
                    "type": .object([
                        "type": .string("string"),
                        "enum": .array([.string("focus"), .string("routine"), .string("call")])
                    ]),
                    "priority": .object([
                        "type": .string("string"),
                        "enum": .array([.string("low"), .string("medium"), .string("high")])
                    ])
                 ], required: ["title"])),

            tool("list_routines", "Список рутин (повторяющихся дел: зал, теннис, посуда и т.п.).",
                 parameters: params([:], required: [])),

            tool("apply_routine", "Разложить рутину на неделю в календарь (создать события на её дни в свободные слоты окна).",
                 parameters: params([
                    "title": prop("string", "Название рутины"),
                    "week_start": prop("string", "Понедельник недели, yyyy-MM-dd (по умолчанию текущая)")
                 ], required: ["title"])),

            tool("list_books", "Список книг с прогрессом чтения.",
                 parameters: params([:], required: []))
        ]
    }

    // MARK: - Исполнение

    @MainActor
    static func execute(name: String, arguments: String, context: ModelContext) -> String {
        let result = runTool(name: name, arguments: arguments, context: context)
        NSLog("TOOLDBG %@ args=%@ => %@", name, arguments, String(result.prefix(600)))
        return result
    }

    @MainActor
    private static func runTool(name: String, arguments: String, context: ModelContext) -> String {
        let args = (try? JSONSerialization.jsonObject(with: Data(arguments.utf8))) as? [String: Any] ?? [:]

        switch name {
        case "list_events":
            let from = parseDate(str(args["from"])) ?? Date()
            let to = parseDate(str(args["to"])) ?? from.addingTimeInterval(7 * 86_400)
            let all = (try? context.fetch(FetchDescriptor<EventItem>())) ?? []
            let inRange = all
                .filter { $0.startDate < to && $0.endDate > from }
                .sorted { $0.startDate < $1.startDate }
            let arr = inRange.map { eventDict($0) }
            return jsonString(["events": arr])

        case "create_event":
            guard let title = str(args["title"]), !title.isEmpty,
                  let start = parseDate(str(args["start"])),
                  let end = parseDate(str(args["end"])) else {
                return jsonString(["error": "Нужны title, start и end (yyyy-MM-dd HH:mm)"])
            }
            let existing = (try? context.fetch(FetchDescriptor<EventItem>())) ?? []
            let conflicts = existing
                .filter { $0.startDate < end && $0.endDate > start }
                .map { $0.title }
            let category = fetchCategory(str(args["category"]), context: context)
            let event = EventItem(title: title, startDate: start, endDate: end,
                                  category: category, source: .agent, note: str(args["note"]))
            context.insert(event)
            try? context.save()
            return jsonString([
                "ok": true,
                "title": title,
                "start": fmt(start),
                "end": fmt(end),
                "category": category?.name ?? "",
                "conflicts": conflicts
            ])

        case "delete_event":
            guard let title = str(args["title"]), !title.isEmpty else {
                return jsonString(["error": "Нужен title"])
            }
            let startHint = parseDate(str(args["start"]))
            let all = (try? context.fetch(FetchDescriptor<EventItem>())) ?? []
            let lower = title.lowercased()
            var matches = all.filter { $0.title.lowercased() == lower }
            if matches.isEmpty { matches = all.filter { $0.title.lowercased().contains(lower) } }
            if let startHint {
                let byStart = matches.filter { abs($0.startDate.timeIntervalSince(startHint)) <= 120 }
                if !byStart.isEmpty { matches = byStart }
            }
            if matches.isEmpty {
                return jsonString(["error": "Событие не найдено", "title": title])
            }
            if matches.count > 1 {
                let candidates = matches
                    .sorted { $0.startDate < $1.startDate }
                    .map { ["title": $0.title, "start": fmt($0.startDate), "end": fmt($0.endDate)] }
                return jsonString([
                    "error": "Найдено несколько событий — уточните время через параметр start",
                    "candidates": candidates
                ])
            }
            let event = matches[0]
            let info: [String: Any] = [
                "title": event.title,
                "start": fmt(event.startDate),
                "end": fmt(event.endDate)
            ]
            context.delete(event)
            try? context.save()
            return jsonString(["ok": true, "deleted": info])

        case "find_free_slots":
            let from = parseDate(str(args["from"])) ?? Date()
            let to = parseDate(str(args["to"])) ?? from.addingTimeInterval(7 * 86_400)
            let dur = intArg(args["duration_minutes"]) ?? 60
            let events = (try? context.fetch(FetchDescriptor<EventItem>())) ?? []
            let slots = SchedulingEngine.freeSlots(events: events, from: from, to: to,
                                                   durationMinutes: dur, bufferMinutes: 10)
            let arr = slots.map { ["start": fmt($0.start), "end": fmt($0.end)] }
            return jsonString(["slots": arr])

        case "get_week_summary":
            let start = parseDate(str(args["week_start"])) ?? Date().startOfWeek()
            let end = Calendar.current.date(byAdding: .day, value: 7, to: start) ?? start
            let all = (try? context.fetch(FetchDescriptor<EventItem>())) ?? []
            let inRange = all
                .filter { $0.startDate < end && $0.endDate > start }
                .sorted { $0.startDate < $1.startDate }
            return jsonString([
                "week_start": fmt(start),
                "events": inRange.map { eventDict($0) }
            ])

        case "list_tasks":
            let status = str(args["status"])
            let all = (try? context.fetch(FetchDescriptor<TaskItem>())) ?? []
            let filtered = status == nil ? all : all.filter { $0.statusRaw == status }
            let arr = filtered.map { t -> [String: Any] in
                ["title": t.title, "status": t.status.title,
                 "priority": t.priority.title, "category": t.category?.name ?? ""]
            }
            return jsonString(["tasks": arr])

        case "create_task":
            guard let title = str(args["title"]), !title.isEmpty else {
                return jsonString(["error": "Нужен title"])
            }
            let category = fetchCategory(str(args["category"]), context: context)
            let due = parseDate(str(args["due"]))
            let effort = Effort(rawValue: str(args["effort"]) ?? "") ?? .medium
            let type = TaskType(rawValue: str(args["type"]) ?? "") ?? .focus
            let priority = Priority(rawValue: str(args["priority"]) ?? "") ?? .medium
            let task = TaskItem(title: title, note: str(args["note"]), category: category,
                                dueDate: due, effort: effort, type: type,
                                priority: priority, status: .inbox)
            context.insert(task)
            try? context.save()
            return jsonString(["ok": true, "title": title])

        case "list_routines":
            let routines = (try? context.fetch(FetchDescriptor<Routine>())) ?? []
            let names = ["Пн", "Вт", "Ср", "Чт", "Пт", "Сб", "Вс"]
            let arr = routines.map { r -> [String: Any] in
                let days = RoutineScheduler.weekdays(from: r.recurrence)
                    .compactMap { (1...7).contains($0) ? names[$0 - 1] : nil }
                let start = String(format: "%02d:%02d", r.windowStartMinutes / 60, r.windowStartMinutes % 60)
                let end = String(format: "%02d:%02d", r.windowEndMinutes / 60, r.windowEndMinutes % 60)
                return ["title": r.title, "days": days, "duration_minutes": r.durationMinutes,
                        "window": "\(start)–\(end)", "category": r.category?.name ?? ""]
            }
            return jsonString(["routines": arr])

        case "apply_routine":
            guard let title = str(args["title"]), !title.isEmpty else {
                return jsonString(["error": "Нужен title"])
            }
            let routines = (try? context.fetch(FetchDescriptor<Routine>())) ?? []
            guard let routine = routines.first(where: { $0.title.lowercased() == title.lowercased() }) else {
                return jsonString(["error": "Рутина не найдена", "title": title])
            }
            let week = (parseDate(str(args["week_start"])) ?? Date()).startOfWeek()
            let count = RoutineScheduler.apply(routine: routine, weekStart: week, context: context)
            return jsonString(["ok": true, "created": count, "week_start": fmt(week)])

        case "list_books":
            let books = (try? context.fetch(FetchDescriptor<Book>())) ?? []
            let arr = books.map { b -> [String: Any] in
                ["title": b.title, "author": b.author ?? "",
                 "current_page": b.currentPage, "total_pages": b.totalPages ?? 0,
                 "goal_minutes_per_day": b.goalMinutesPerDay]
            }
            return jsonString(["books": arr])

        default:
            return jsonString(["error": "Неизвестный инструмент: \(name)"])
        }
    }

    // MARK: - Помощники

    private static func eventDict(_ e: EventItem) -> [String: Any] {
        ["title": e.title,
         "start": fmt(e.startDate),
         "end": fmt(e.endDate),
         "category": e.category?.name ?? "",
         "note": e.note ?? ""]
    }

    private static func fetchCategory(_ name: String?, context: ModelContext) -> Category? {
        guard let name, !name.isEmpty else { return nil }
        let cats = (try? context.fetch(FetchDescriptor<Category>())) ?? []
        return cats.first { $0.name.lowercased() == name.lowercased() }
    }

    private static func str(_ v: Any?) -> String? {
        if let s = v as? String { return s.isEmpty ? nil : s }
        return nil
    }

    private static func intArg(_ v: Any?) -> Int? {
        if let i = v as? Int { return i }
        if let n = v as? NSNumber { return n.intValue }
        if let s = v as? String { return Int(s) }
        return nil
    }

    private static func jsonString(_ obj: [String: Any]) -> String {
        if let data = try? JSONSerialization.data(withJSONObject: obj, options: [.withoutEscapingSlashes]),
           let s = String(data: data, encoding: .utf8) {
            return s
        }
        return "{}"
    }

    static func parseDate(_ s: String?) -> Date? {
        guard let raw = s?.trimmingCharacters(in: .whitespacesAndNewlines), !raw.isEmpty else { return nil }
        let variants = [raw,
                        raw.replacingOccurrences(of: "T", with: " "),
                        raw.replacingOccurrences(of: "Z", with: "")]
        let formats = [
            "yyyy-MM-dd HH:mm", "yyyy-MM-dd HH:mm:ss",
            "yyyy-MM-dd'T'HH:mm", "yyyy-MM-dd'T'HH:mm:ss",
            "dd.MM.yyyy HH:mm", "dd.MM.yyyy",
            "dd.MM HH:mm", "d.MM HH:mm",
            "yyyy-MM-dd"
        ]
        for v in variants {
            for f in formats {
                let df = DateFormatter()
                df.locale = Locale(identifier: "en_US_POSIX")
                df.timeZone = .current
                df.dateFormat = f
                df.isLenient = true
                if let d = df.date(from: v) { return d }
            }
        }
        let iso = ISO8601DateFormatter()
        if let d = iso.date(from: raw) { return d }
        iso.formatOptions = [.withInternetDateTime, .withFractionalSeconds]
        if let d = iso.date(from: raw) { return d }
        // Последняя попытка — распознать дату/время естественным образом.
        if let det = try? NSDataDetector(types: NSTextCheckingResult.CheckingType.date.rawValue),
           let m = det.firstMatch(in: raw, options: [], range: NSRange(raw.startIndex..., in: raw)),
           let d = m.date {
            return d
        }
        return nil
    }

    private static let localFormatter: DateFormatter = {
        let df = DateFormatter()
        df.locale = Locale(identifier: "ru_RU")
        df.timeZone = .current
        df.dateFormat = "yyyy-MM-dd HH:mm"
        return df
    }()

    static func fmt(_ d: Date) -> String { localFormatter.string(from: d) }

    // MARK: - Схемы (помощники)

    private static func tool(_ name: String, _ desc: String, parameters: JSONValue) -> DSTool {
        DSTool(function: DSFunctionDef(name: name, description: desc, parameters: parameters))
    }

    private static func prop(_ type: String, _ desc: String) -> JSONValue {
        .object(["type": .string(type), "description": .string(desc)])
    }

    private static func params(_ properties: [String: JSONValue], required: [String]) -> JSONValue {
        .object([
            "type": .string("object"),
            "properties": .object(properties),
            "required": .array(required.map { .string($0) })
        ])
    }
}

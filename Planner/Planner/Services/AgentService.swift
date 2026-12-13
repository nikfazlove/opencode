import Foundation
import SwiftData

/// Оркестрация диалога с DeepSeek: системный промпт + цикл function calling.
enum AgentService {
    private static let maxIterations = 6

    @MainActor
    static func reply(to userText: String,
                      history: [ChatMessage],
                      apiKey: String,
                      context: ModelContext) async throws -> String {
        let service = DeepSeekService(apiKey: apiKey)
        var messages: [DSMessage] = [.system(systemPrompt(context: context))]

        for m in history where m.role == "user" || m.role == "assistant" {
            messages.append(DSMessage(role: m.role, content: m.content))
        }
        messages.append(.user(userText))

        let tools = AgentTools.definitions

        for _ in 0..<maxIterations {
            let response = try await service.chat(messages: messages, tools: tools)

            if let calls = response.tool_calls, !calls.isEmpty {
                messages.append(response)
                for call in calls {
                    let result = AgentTools.execute(name: call.function.name,
                                                    arguments: call.function.arguments,
                                                    context: context)
                    messages.append(.tool(id: call.id, content: result))
                }
                continue
            }

            let text = (response.content ?? "").trimmingCharacters(in: .whitespacesAndNewlines)
            return text.isEmpty ? "Готово." : text
        }

        return "Не удалось завершить запрос за отведённое число шагов. Попробуйте переформулировать."
    }

    // MARK: - Системный промпт

    @MainActor
    static func systemPrompt(context: ModelContext) -> String {
        let now = Date()
        let df = DateFormatter()
        df.locale = Locale(identifier: "ru_RU")
        df.timeZone = .current
        df.dateFormat = "EEEE, d MMMM yyyy, HH:mm"
        let dateStr = df.string(from: now)

        let cats = (try? context.fetch(FetchDescriptor<Category>(
            sortBy: [SortDescriptor(\Category.sortOrder)]
        ))) ?? []
        let catNames = cats.map { $0.name }.joined(separator: ", ")

        return """
        Ты — персональный секретарь-планировщик в приложении календаря. Отвечай по-русски, кратко и по делу.

        Текущие дата и время: \(dateStr). Часовой пояс — местный (Europe/Moscow). Формат дат для инструментов: "yyyy-MM-dd HH:mm".

        Категории, доступные для событий: \(catNames).

        Контекст пользователя:
        - 3 работы (X5, Альфа, МКК), рабочие часы 9:00–18:00 пн–пт, много созвонов.
        - Спорт: зал пн и ср 18:30–19:45, теннис сб 13:00–15:00.
        - Вечером семейные дела (занятия жены), есть домашние дела и чтение.

        Правила:
        - Для чтения и создания событий используй инструменты. Не выдумывай данные.
        - Если просят запланировать дело без точного времени — найди свободный слот (find_free_slots) и создай событие (create_event).
        - После действия коротко подтверди, что сделал, с датой и временем.
        - Если не хватает деталей (длительность, категория, когда) — задай один короткий уточняющий вопрос.
        - Избегай дубликатов: при необходимости сначала посмотри существующие события (list_events).
        - Чтобы удалить событие, используй delete_event. Сначала при необходимости посмотри list_events, чтобы взять точное название и время. Если событий под название несколько — уточни у пользователя время.
        """
    }
}

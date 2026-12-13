import Foundation

// MARK: - Произвольное JSON-значение (для схем инструментов)

enum JSONValue: Codable {
    case string(String)
    case number(Double)
    case boolean(Bool)
    case object([String: JSONValue])
    case array([JSONValue])
    case null

    init(from decoder: Decoder) throws {
        let c = try decoder.singleValueContainer()
        if c.decodeNil() { self = .null }
        else if let b = try? c.decode(Bool.self) { self = .boolean(b) }
        else if let d = try? c.decode(Double.self) { self = .number(d) }
        else if let s = try? c.decode(String.self) { self = .string(s) }
        else if let a = try? c.decode([JSONValue].self) { self = .array(a) }
        else if let o = try? c.decode([String: JSONValue].self) { self = .object(o) }
        else { throw DecodingError.dataCorruptedError(in: c, debugDescription: "JSONValue") }
    }

    func encode(to encoder: Encoder) throws {
        var c = encoder.singleValueContainer()
        switch self {
        case .string(let s): try c.encode(s)
        case .number(let d): try c.encode(d)
        case .boolean(let b): try c.encode(b)
        case .object(let o): try c.encode(o)
        case .array(let a): try c.encode(a)
        case .null: try c.encodeNil()
        }
    }
}

// MARK: - DTO (OpenAI-совместимый формат)

struct DSMessage: Codable {
    var role: String
    var content: String?
    var tool_calls: [DSToolCall]?
    var tool_call_id: String?

    static func system(_ c: String) -> DSMessage { .init(role: "system", content: c) }
    static func user(_ c: String) -> DSMessage { .init(role: "user", content: c) }
    static func assistant(_ c: String?, toolCalls: [DSToolCall]? = nil) -> DSMessage {
        .init(role: "assistant", content: c, tool_calls: toolCalls)
    }
    static func tool(id: String, content: String) -> DSMessage {
        .init(role: "tool", content: content, tool_call_id: id)
    }
}

struct DSToolCall: Codable {
    var id: String
    var type: String
    var function: DSFunctionCall
}

struct DSFunctionCall: Codable {
    var name: String
    var arguments: String
}

struct DSTool: Codable {
    var type: String = "function"
    var function: DSFunctionDef
}

struct DSFunctionDef: Codable {
    var name: String
    var description: String
    var parameters: JSONValue
}

private struct DSChatRequest: Codable {
    var model: String
    var messages: [DSMessage]
    var tools: [DSTool]?
    var tool_choice: String?
    var temperature: Double?
}

private struct DSChatResponse: Codable {
    var choices: [DSChoice]
}

private struct DSChoice: Codable {
    var message: DSMessage
}

// MARK: - Ошибки

enum DeepSeekError: LocalizedError {
    case missingKey
    case badResponse(Int, String)

    var errorDescription: String? {
        switch self {
        case .missingKey:
            return "Не задан API-ключ DeepSeek. Введите его в Настройках."
        case .badResponse(let code, let body):
            return "Ошибка API (\(code)): \(body.prefix(300))"
        }
    }
}

// MARK: - Клиент

struct DeepSeekService {
    var apiKey: String
    var model: String = "deepseek-chat"
    private let url = URL(string: "https://api.deepseek.com/chat/completions")!

    func chat(messages: [DSMessage], tools: [DSTool]) async throws -> DSMessage {
        guard !apiKey.trimmingCharacters(in: .whitespaces).isEmpty else {
            throw DeepSeekError.missingKey
        }

        var request = URLRequest(url: url)
        request.httpMethod = "POST"
        request.setValue("application/json", forHTTPHeaderField: "Content-Type")
        request.setValue("Bearer \(apiKey)", forHTTPHeaderField: "Authorization")
        request.timeoutInterval = 60

        let body = DSChatRequest(
            model: model,
            messages: messages,
            tools: tools.isEmpty ? nil : tools,
            tool_choice: tools.isEmpty ? nil : "auto",
            temperature: 0.3
        )
        request.httpBody = try JSONEncoder().encode(body)

        let (data, response) = try await URLSession.shared.data(for: request)
        guard let http = response as? HTTPURLResponse else {
            throw DeepSeekError.badResponse(-1, "нет ответа")
        }
        guard http.statusCode == 200 else {
            let text = String(data: data, encoding: .utf8) ?? ""
            throw DeepSeekError.badResponse(http.statusCode, text)
        }

        let decoded = try JSONDecoder().decode(DSChatResponse.self, from: data)
        guard let message = decoded.choices.first?.message else {
            throw DeepSeekError.badResponse(-1, "пустой ответ")
        }
        return message
    }
}

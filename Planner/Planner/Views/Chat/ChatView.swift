import SwiftUI
import SwiftData

struct ChatView: View {
    @Environment(\.modelContext) private var context
    @Query(sort: \ChatMessage.timestamp) private var messages: [ChatMessage]
    @State private var input = ""
    @State private var isWorking = false
    @State private var hasKey = true
    @StateObject private var speech = SpeechRecognizer()
    @FocusState private var inputFocused: Bool

    var body: some View {
        NavigationStack {
            VStack(spacing: 0) {
                messageList
                if let err = speech.errorText {
                    Text(err)
                        .font(.caption)
                        .foregroundStyle(.red)
                        .frame(maxWidth: .infinity, alignment: .leading)
                        .padding(.horizontal)
                }
                Divider()
                inputBar
            }
            .onChange(of: speech.transcript) { _, newValue in
                if !newValue.isEmpty { input = newValue }
            }
            .navigationTitle("Чат")
            .navigationBarTitleDisplayMode(.inline)
            .onAppear {
                hasKey = !((KeychainService.read(key: "deepseekAPIKey") ?? "").isEmpty)
            }
            .toolbar {
                ToolbarItem(placement: .topBarTrailing) {
                    Button { clearChat() } label: {
                        Image(systemName: "trash")
                    }
                    .disabled(messages.isEmpty || isWorking)
                }
                ToolbarItemGroup(placement: .keyboard) {
                    Spacer()
                    Button("Готово") { inputFocused = false }
                }
            }
        }
    }

    // MARK: - Лента

    private var messageList: some View {
        ScrollViewReader { proxy in
            ScrollView {
                LazyVStack(spacing: 10) {
                    if messages.isEmpty {
                        welcome
                    }
                    ForEach(messages) { m in
                        MessageBubble(message: m)
                            .id(m.persistentModelID)
                    }
                    if isWorking {
                        HStack(spacing: 8) {
                            ProgressView()
                            Text("Думаю…")
                                .font(.caption)
                                .foregroundStyle(.secondary)
                            Spacer()
                        }
                        .id("working")
                    }
                }
                .padding()
            }
            .scrollDismissesKeyboard(.interactively)
            .simultaneousGesture(TapGesture().onEnded { inputFocused = false })
            .onChange(of: messages.count) { _, _ in scrollToBottom(proxy) }
            .onChange(of: isWorking) { _, _ in scrollToBottom(proxy) }
        }
    }

    private func scrollToBottom(_ proxy: ScrollViewProxy) {
        if isWorking {
            withAnimation { proxy.scrollTo("working", anchor: .bottom) }
        } else if let last = messages.last {
            withAnimation { proxy.scrollTo(last.persistentModelID, anchor: .bottom) }
        }
    }

    private var welcome: some View {
        VStack(spacing: 10) {
            Image(systemName: "bubble.left.and.bubble.right")
                .font(.largeTitle)
                .foregroundStyle(.secondary)
            Text("Напишите задачу агенту")
                .font(.headline)
            Text("Например: «Поставь созвон по X5 завтра в 15:00 на час» или «Когда на этой неделе я успею почитать 30 минут?»")
                .font(.caption)
                .foregroundStyle(.secondary)
                .multilineTextAlignment(.center)
            if !hasKey {
                Label("Сначала добавьте API-ключ DeepSeek в Настройках (шестерёнка в календаре)", systemImage: "key")
                    .font(.caption)
                    .foregroundStyle(.orange)
                    .multilineTextAlignment(.center)
                    .padding(.top, 6)
            }
        }
        .padding()
    }

    // MARK: - Ввод

    private var inputBar: some View {
        HStack(spacing: 8) {
            Button {
                speech.toggle()
            } label: {
                Image(systemName: speech.isRecording ? "mic.fill" : "mic")
                    .font(.title2)
                    .foregroundStyle(speech.isRecording ? Color.red : Color.accentColor)
            }
            .disabled(isWorking)

            TextField(speech.isRecording ? "Говорите…" : "Сообщение…", text: $input, axis: .vertical)
                .lineLimit(1...4)
                .padding(10)
                .background(Color(uiColor: .secondarySystemBackground), in: RoundedRectangle(cornerRadius: 18))
                .disabled(isWorking)
                .focused($inputFocused)

            Button {
                send()
            } label: {
                Image(systemName: "arrow.up.circle.fill")
                    .font(.title2)
            }
            .disabled(!canSend)
        }
        .padding(.horizontal)
        .padding(.vertical, 8)
    }

    private var canSend: Bool {
        !isWorking && !input.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty
    }

    private func send() {
        let text = input.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !text.isEmpty, !isWorking else { return }
        input = ""
        let history = messages
        context.insert(ChatMessage(role: "user", content: text))
        try? context.save()
        isWorking = true

        let apiKey = KeychainService.read(key: "deepseekAPIKey") ?? ""
        Task { @MainActor in
            do {
                let reply = try await AgentService.reply(to: text, history: history, apiKey: apiKey, context: context)
                context.insert(ChatMessage(role: "assistant", content: reply))
            } catch {
                context.insert(ChatMessage(role: "assistant", content: "⚠️ \(error.localizedDescription)"))
            }
            try? context.save()
            isWorking = false
        }
    }

    private func clearChat() {
        for m in messages { context.delete(m) }
        try? context.save()
    }
}

private struct MessageBubble: View {
    let message: ChatMessage

    var body: some View {
        HStack {
            if message.role == "user" { Spacer(minLength: 40) }
            Text(message.content)
                .padding(10)
                .background(background, in: RoundedRectangle(cornerRadius: 14))
                .foregroundStyle(message.role == "user" ? .white : .primary)
            if message.role != "user" { Spacer(minLength: 40) }
        }
    }

    private var background: Color {
        message.role == "user" ? .accentColor : Color(uiColor: .secondarySystemBackground)
    }
}

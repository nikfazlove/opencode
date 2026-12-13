import SwiftUI
import SwiftData
import Foundation

struct EventEditorView: View {
    @Environment(\.dismiss) private var dismiss
    @Environment(\.modelContext) private var context
    @Query(sort: \Category.sortOrder) private var categories: [Category]

    private let event: EventItem?

    @State private var title: String
    @State private var start: Date
    @State private var end: Date
    @State private var category: Category?
    @State private var note: String

    init(event: EventItem? = nil, startDate: Date = Date()) {
        self.event = event
        _title = State(initialValue: event?.title ?? "")
        _start = State(initialValue: event?.startDate ?? startDate)
        _end = State(initialValue: event?.endDate ?? startDate.addingTimeInterval(3600))
        _category = State(initialValue: event?.category)
        _note = State(initialValue: event?.note ?? "")
    }

    var body: some View {
        NavigationStack {
            Form {
                Section("Событие") {
                    TextField("Название", text: $title)
                    DatePicker("Начало", selection: $start)
                    DatePicker("Конец", selection: $end, in: start...)
                    Picker("Категория", selection: $category) {
                        Text("Без категории").tag(Category?.none)
                        ForEach(categories) { c in
                            Text(c.name).tag(Category?.some(c))
                        }
                    }
                    TextField("Заметка", text: $note, axis: .vertical)
                        .lineLimit(2...5)
                }
                if !detectedLinks.isEmpty {
                    Section("Ссылки") {
                        ForEach(detectedLinks, id: \.absoluteString) { url in
                            Link(destination: url) {
                                Label(url.absoluteString, systemImage: "link")
                                    .lineLimit(1)
                            }
                        }
                    }
                }
            }
            .navigationTitle(event == nil ? "Новое событие" : "Событие")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("Отмена") { dismiss() }
                }
                ToolbarItem(placement: .confirmationAction) {
                    Button("Сохранить") { save() }
                        .disabled(title.trimmingCharacters(in: .whitespaces).isEmpty)
                }
            }
        }
    }

    private var detectedLinks: [URL] {
        guard !note.isEmpty else { return [] }
        let detector = try? NSDataDetector(types: NSTextCheckingResult.CheckingType.link.rawValue)
        let range = NSRange(note.startIndex..., in: note)
        let matches = detector?.matches(in: note, options: [], range: range) ?? []
        return matches.compactMap { $0.url }
    }

    private func save() {
        if let event {
            event.title = title
            event.startDate = start
            event.endDate = end
            event.category = category
            event.note = note.isEmpty ? nil : note
        } else {
            context.insert(EventItem(
                title: title,
                startDate: start,
                endDate: end,
                category: category,
                source: .manual,
                note: note.isEmpty ? nil : note
            ))
        }
        try? context.save()
        dismiss()
    }
}

import SwiftUI
import SwiftData

struct BooksView: View {
    @Environment(\.modelContext) private var context
    @Query(sort: \Book.title) private var books: [Book]
    @State private var showingEditor = false
    @State private var editing: Book?

    var body: some View {
        List {
            ForEach(books) { b in
                VStack(alignment: .leading, spacing: 5) {
                    Text(b.title)
                    if let author = b.author, !author.isEmpty {
                        Text(author).font(.caption).foregroundStyle(.secondary)
                    }
                    if let total = b.totalPages, total > 0 {
                        ProgressView(value: b.progress)
                    }
                    Text(subtitle(b)).font(.caption2).foregroundStyle(.secondary)
                }
                .contentShape(Rectangle())
                .onTapGesture { editing = b }
            }
            .onDelete(perform: delete)
        }
        .overlay {
            if books.isEmpty {
                ContentUnavailableView(
                    "Нет книг",
                    systemImage: "book",
                    description: Text("Добавьте книги, которые хотите прочитать. Цель — сколько минут в день уделять чтению.")
                )
            }
        }
        .navigationTitle("Книги")
        .navigationBarTitleDisplayMode(.inline)
        .toolbar {
            ToolbarItem(placement: .topBarTrailing) {
                Button { showingEditor = true } label: { Image(systemName: "plus") }
            }
        }
        .sheet(isPresented: $showingEditor) { BookEditorView() }
        .sheet(item: $editing) { book in BookEditorView(book: book) }
    }

    private func subtitle(_ b: Book) -> String {
        var parts: [String] = []
        if let total = b.totalPages, total > 0 {
            parts.append("\(b.currentPage)/\(total) стр")
        } else if b.currentPage > 0 {
            parts.append("\(b.currentPage) стр")
        }
        parts.append("цель \(b.goalMinutesPerDay) мин/день")
        return parts.joined(separator: " · ")
    }

    private func delete(at offsets: IndexSet) {
        for i in offsets { context.delete(books[i]) }
        try? context.save()
    }
}

struct BookEditorView: View {
    @Environment(\.dismiss) private var dismiss
    @Environment(\.modelContext) private var context

    private let book: Book?

    @State private var title: String
    @State private var author: String
    @State private var hasTotalPages: Bool
    @State private var totalPages: Int
    @State private var currentPage: Int
    @State private var goalMinutes: Int

    init(book: Book? = nil) {
        self.book = book
        _title = State(initialValue: book?.title ?? "")
        _author = State(initialValue: book?.author ?? "")
        _hasTotalPages = State(initialValue: book?.totalPages != nil)
        _totalPages = State(initialValue: book?.totalPages ?? 300)
        _currentPage = State(initialValue: book?.currentPage ?? 0)
        _goalMinutes = State(initialValue: book?.goalMinutesPerDay ?? 60)
    }

    var body: some View {
        NavigationStack {
            Form {
                Section("Книга") {
                    TextField("Название", text: $title)
                    TextField("Автор", text: $author)
                }
                Section("Прогресс") {
                    Toggle("Указать число страниц", isOn: $hasTotalPages)
                    if hasTotalPages {
                        Stepper("Всего страниц: \(totalPages)", value: $totalPages, in: 10...2000, step: 10)
                        Stepper("Прочитано: \(currentPage)", value: $currentPage, in: 0...totalPages, step: 5)
                    } else {
                        Stepper("Прочитано страниц: \(currentPage)", value: $currentPage, in: 0...5000, step: 5)
                    }
                }
                Section("Цель чтения") {
                    Stepper("\(goalMinutes) мин в день", value: $goalMinutes, in: 5...240, step: 5)
                }
            }
            .navigationTitle(book == nil ? "Новая книга" : "Книга")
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

    private func save() {
        let total = hasTotalPages ? totalPages : nil
        let safeCurrent = total.map { min(currentPage, $0) } ?? currentPage
        if let book {
            book.title = title
            book.author = author.isEmpty ? nil : author
            book.totalPages = total
            book.currentPage = safeCurrent
            book.goalMinutesPerDay = goalMinutes
        } else {
            context.insert(Book(title: title,
                                author: author.isEmpty ? nil : author,
                                totalPages: total,
                                currentPage: safeCurrent,
                                goalMinutesPerDay: goalMinutes))
        }
        try? context.save()
        dismiss()
    }
}

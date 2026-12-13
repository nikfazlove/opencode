import SwiftUI
import SwiftData

struct TaskEditorView: View {
    @Environment(\.dismiss) private var dismiss
    @Environment(\.modelContext) private var context
    @Query(sort: \Category.sortOrder) private var categories: [Category]

    private let task: TaskItem?

    @State private var title: String
    @State private var note: String
    @State private var category: Category?
    @State private var dueDate: Date?
    @State private var hasDueDate: Bool
    @State private var effort: Effort
    @State private var type: TaskType
    @State private var priority: Priority

    init(task: TaskItem? = nil) {
        self.task = task
        _title = State(initialValue: task?.title ?? "")
        _note = State(initialValue: task?.note ?? "")
        _category = State(initialValue: task?.category)
        _dueDate = State(initialValue: task?.dueDate ?? Date())
        _hasDueDate = State(initialValue: task?.dueDate != nil)
        _effort = State(initialValue: task?.effort ?? .medium)
        _type = State(initialValue: task?.type ?? .focus)
        _priority = State(initialValue: task?.priority ?? .medium)
    }

    var body: some View {
        NavigationStack {
            Form {
                Section("Задача") {
                    TextField("Название", text: $title)
                    TextField("Заметка", text: $note, axis: .vertical)
                        .lineLimit(2...5)
                    Picker("Категория", selection: $category) {
                        Text("Без категории").tag(Category?.none)
                        ForEach(categories) { c in
                            Text(c.name).tag(Category?.some(c))
                        }
                    }
                }
                Section("Параметры") {
                    Picker("Размер", selection: $effort) {
                        ForEach(Effort.allCases) { Text($0.title).tag($0) }
                    }
                    Picker("Тип", selection: $type) {
                        ForEach(TaskType.allCases) { Text($0.title).tag($0) }
                    }
                    Picker("Приоритет", selection: $priority) {
                        ForEach(Priority.allCases) { Text($0.title).tag($0) }
                    }
                    Toggle("Дедлайн", isOn: $hasDueDate)
                    if hasDueDate {
                        DatePicker("До", selection: Binding(
                            get: { dueDate ?? Date() },
                            set: { dueDate = $0 }
                        ))
                    }
                }
            }
            .navigationTitle(task == nil ? "Новая задача" : "Задача")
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
        if let task {
            task.title = title
            task.note = note.isEmpty ? nil : note
            task.category = category
            task.dueDate = hasDueDate ? dueDate : nil
            task.effortRaw = effort.rawValue
            task.typeRaw = type.rawValue
            task.priorityRaw = priority.rawValue
        } else {
            context.insert(TaskItem(
                title: title,
                note: note.isEmpty ? nil : note,
                category: category,
                dueDate: hasDueDate ? dueDate : nil,
                effort: effort,
                type: type,
                priority: priority,
                status: .inbox
            ))
        }
        try? context.save()
        dismiss()
    }
}

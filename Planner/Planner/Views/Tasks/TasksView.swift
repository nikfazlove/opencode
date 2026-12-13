import SwiftUI
import SwiftData

struct TasksView: View {
    @Query(sort: \TaskItem.createdAt, order: .reverse) private var tasks: [TaskItem]
    @State private var showingEditor = false

    var body: some View {
        NavigationStack {
            List {
                Section("Входящие") { taskRows(for: .inbox) }
                Section("В графике") { taskRows(for: .scheduled) }
                Section("Готово") { taskRows(for: .done) }
                Section {
                    NavigationLink { RoutinesView() } label: {
                        Label("Рутины", systemImage: "repeat")
                    }
                    NavigationLink { BooksView() } label: {
                        Label("Книги", systemImage: "book")
                    }
                }
            }
            .navigationTitle("Задачи")
            .toolbar {
                ToolbarItem(placement: .topBarTrailing) {
                    Button { showingEditor = true } label: {
                        Image(systemName: "plus")
                    }
                }
            }
            .sheet(isPresented: $showingEditor) {
                TaskEditorView()
            }
        }
    }

    private func taskRows(for status: TaskStatus) -> some View {
        ForEach(tasks.filter { $0.status == status }) { task in
            TaskRow(task: task)
        }
    }
}

private struct TaskRow: View {
    @Environment(\.modelContext) private var context
    let task: TaskItem

    var body: some View {
        HStack {
            Circle()
                .fill(Color(hex: task.category?.colorHex ?? "94A3B8"))
                .frame(width: 10, height: 10)
            VStack(alignment: .leading, spacing: 2) {
                Text(task.title)
                    .strikethrough(task.status == .done)
                HStack(spacing: 6) {
                    Text(task.priority.title).font(.caption2)
                    Text(task.effort.title).font(.caption2)
                    if let due = task.dueDate {
                        Text(due, format: .dateTime.day().month())
                            .font(.caption2)
                    }
                }
                .foregroundStyle(.secondary)
            }
            Spacer()
            Menu {
                ForEach(TaskStatus.allCases) { s in
                    Button {
                        task.status = s
                        try? context.save()
                    } label: {
                        if task.status == s {
                            Label(s.title, systemImage: "checkmark")
                        } else {
                            Text(s.title)
                        }
                    }
                }
            } label: {
                Image(systemName: "ellipsis.circle")
            }
        }
    }
}

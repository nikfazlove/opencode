import SwiftUI
import SwiftData

struct RoutinesView: View {
    @Environment(\.modelContext) private var context
    @Query(sort: \Routine.title) private var routines: [Routine]
    @State private var showingEditor = false
    @State private var message: String?

    var body: some View {
        List {
            ForEach(routines) { r in
                VStack(alignment: .leading, spacing: 3) {
                    HStack(spacing: 8) {
                        Circle()
                            .fill(Color(hex: r.category?.colorHex ?? "64748B"))
                            .frame(width: 10, height: 10)
                        Text(r.title)
                    }
                    Text(subtitle(r))
                        .font(.caption)
                        .foregroundStyle(.secondary)
                }
            }
            .onDelete(perform: delete)
        }
        .overlay {
            if routines.isEmpty {
                ContentUnavailableView(
                    "Нет рутин",
                    systemImage: "repeat",
                    description: Text("Рутины — повторяющиеся дела (зал, посуда, теннис). Добавьте кнопкой «+».")
                )
            }
        }
        .navigationTitle("Рутины")
        .navigationBarTitleDisplayMode(.inline)
        .toolbar {
            ToolbarItem(placement: .topBarLeading) {
                Button("На неделю") { applyAll() }
                    .disabled(routines.isEmpty)
            }
            ToolbarItem(placement: .topBarTrailing) {
                Button { showingEditor = true } label: { Image(systemName: "plus") }
            }
        }
        .alert("Готово", isPresented: Binding(
            get: { message != nil },
            set: { if !$0 { message = nil } }
        )) {
            Button("OK") { message = nil }
        } message: {
            Text(message ?? "")
        }
        .sheet(isPresented: $showingEditor) { RoutineEditorView() }
    }

    private func subtitle(_ r: Routine) -> String {
        let names = ["Пн", "Вт", "Ср", "Чт", "Пт", "Сб", "Вс"]
        let days = RoutineScheduler.weekdays(from: r.recurrence)
            .compactMap { (1...7).contains($0) ? names[$0 - 1] : nil }
        let start = String(format: "%02d:%02d", r.windowStartMinutes / 60, r.windowStartMinutes % 60)
        let end = String(format: "%02d:%02d", r.windowEndMinutes / 60, r.windowEndMinutes % 60)
        return "\(days.joined(separator: ", ")) · \(r.durationMinutes) мин · окно \(start)–\(end)"
    }

    private func delete(at offsets: IndexSet) {
        for i in offsets { context.delete(routines[i]) }
        try? context.save()
    }

    private func applyAll() {
        let week = Date().startOfWeek()
        var total = 0
        for r in routines where r.isEnabled {
            total += RoutineScheduler.apply(routine: r, weekStart: week, context: context)
        }
        message = "Добавлено событий на неделю: \(total)"
    }
}

struct RoutineEditorView: View {
    @Environment(\.dismiss) private var dismiss
    @Environment(\.modelContext) private var context
    @Query(sort: \Category.sortOrder) private var categories: [Category]

    private let routine: Routine?

    @State private var title: String
    @State private var category: Category?
    @State private var durationMinutes: Int
    @State private var days: Set<Int>
    @State private var windowStart: Date
    @State private var windowEnd: Date

    init(routine: Routine? = nil) {
        self.routine = routine
        let cal = Calendar.current
        let base = Date()
        let dStart = cal.date(bySettingHour: 18, minute: 0, second: 0, of: base) ?? base
        let dEnd = cal.date(bySettingHour: 20, minute: 0, second: 0, of: base) ?? base
        _title = State(initialValue: routine?.title ?? "")
        _category = State(initialValue: routine?.category)
        _durationMinutes = State(initialValue: routine?.durationMinutes ?? 60)
        _days = State(initialValue: Set(RoutineScheduler.weekdays(from: routine?.recurrence ?? "weekly:1")))
        _windowStart = State(initialValue: routine.flatMap {
            cal.date(bySettingHour: $0.windowStartMinutes / 60, minute: $0.windowStartMinutes % 60, second: 0, of: base)
        } ?? dStart)
        _windowEnd = State(initialValue: routine.flatMap {
            cal.date(bySettingHour: $0.windowEndMinutes / 60, minute: $0.windowEndMinutes % 60, second: 0, of: base)
        } ?? dEnd)
    }

    var body: some View {
        NavigationStack {
            Form {
                Section("Рутина") {
                    TextField("Название", text: $title)
                    Picker("Категория", selection: $category) {
                        Text("Без категории").tag(Category?.none)
                        ForEach(categories) { c in
                            Text(c.name).tag(Category?.some(c))
                        }
                    }
                    Stepper("Длительность: \(durationMinutes) мин", value: $durationMinutes, in: 5...240, step: 5)
                }
                Section("Дни недели") {
                    HStack(spacing: 4) {
                        ForEach(1...7, id: \.self) { d in
                            Button {
                                if days.contains(d) { days.remove(d) } else { days.insert(d) }
                            } label: {
                                Text(shortDay(d))
                                    .font(.caption)
                                    .frame(maxWidth: .infinity)
                                    .padding(.vertical, 6)
                                    .background(days.contains(d) ? Color.accentColor : Color(uiColor: .secondarySystemBackground),
                                                in: RoundedRectangle(cornerRadius: 8))
                                    .foregroundStyle(days.contains(d) ? .white : .primary)
                            }
                            .buttonStyle(.plain)
                        }
                    }
                }
                Section("Гибкое окно") {
                    DatePicker("С", selection: $windowStart, displayedComponents: .hourAndMinute)
                    DatePicker("До", selection: $windowEnd, displayedComponents: .hourAndMinute)
                }
            }
            .navigationTitle(routine == nil ? "Новая рутина" : "Рутина")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("Отмена") { dismiss() }
                }
                ToolbarItem(placement: .confirmationAction) {
                    Button("Сохранить") { save() }
                        .disabled(title.trimmingCharacters(in: .whitespaces).isEmpty || days.isEmpty)
                }
            }
        }
    }

    private func shortDay(_ d: Int) -> String {
        ["Пн", "Вт", "Ср", "Чт", "Пт", "Сб", "Вс"][max(0, min(6, d - 1))]
    }

    private func minutes(_ date: Date) -> Int {
        let c = Calendar.current.dateComponents([.hour, .minute], from: date)
        return (c.hour ?? 0) * 60 + (c.minute ?? 0)
    }

    private func save() {
        let rec = RoutineScheduler.recurrence(from: days)
        if let routine {
            routine.title = title
            routine.category = category
            routine.durationMinutes = durationMinutes
            routine.recurrence = rec
            routine.windowStartMinutes = minutes(windowStart)
            routine.windowEndMinutes = minutes(windowEnd)
        } else {
            context.insert(Routine(title: title,
                                   category: category,
                                   durationMinutes: durationMinutes,
                                   recurrence: rec,
                                   windowStartMinutes: minutes(windowStart),
                                   windowEndMinutes: minutes(windowEnd),
                                   isEnabled: true))
        }
        try? context.save()
        dismiss()
    }
}

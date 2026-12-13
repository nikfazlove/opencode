import SwiftUI
import SwiftData

struct SettingsView: View {
    @Environment(\.dismiss) private var dismiss
    @Environment(\.modelContext) private var context
    @Query(sort: \Category.sortOrder) private var categories: [Category]

    @AppStorage("workHoursStart") private var workStart = "09:00"
    @AppStorage("workHoursEnd") private var workEnd = "18:00"
    @AppStorage("bufferMinutes") private var bufferMinutes = 15

    @AppStorage("notifEnabled") private var notifEnabled = false
    @AppStorage("reminderMinutes") private var reminderMinutes = 10
    @AppStorage("morningEnabled") private var morningEnabled = true
    @AppStorage("morningMinutes") private var morningMinutes = 8 * 60 + 30
    @AppStorage("eveningEnabled") private var eveningEnabled = true
    @AppStorage("eveningMinutes") private var eveningMinutes = 21 * 60

    @Query(sort: \EventItem.startDate) private var events: [EventItem]

    @State private var apiKey = ""
    @State private var newCategoryName = ""

    var body: some View {
        NavigationStack {
            Form {
                Section("Категории") {
                    ForEach(categories) { cat in
                        HStack {
                            Image(systemName: cat.iconName)
                                .foregroundStyle(Color(hex: cat.colorHex))
                            Text(cat.name)
                        }
                    }
                    .onDelete(perform: deleteCategories)
                    HStack {
                        TextField("Новая категория", text: $newCategoryName)
                        Button("Добавить") { addCategory() }
                            .disabled(newCategoryName.trimmingCharacters(in: .whitespaces).isEmpty)
                    }
                }
                Section("Рабочие часы") {
                    TextField("Начало (напр. 09:00)", text: $workStart)
                    TextField("Конец (напр. 18:00)", text: $workEnd)
                }
                Section("Буфер между задачами") {
                    Stepper("\(bufferMinutes) мин", value: $bufferMinutes, in: 0...60, step: 5)
                }
                Section("Уведомления") {
                    Toggle("Напоминать о событиях", isOn: $notifEnabled)
                        .onChange(of: notifEnabled) { _, on in
                            if on { Task { await NotificationService.requestAuthorization() } }
                        }
                    if notifEnabled {
                        Stepper("За \(reminderMinutes) мин до начала",
                                value: $reminderMinutes, in: 5...120, step: 5)
                    }
                    Toggle("Утренний брифинг", isOn: $morningEnabled)
                    if morningEnabled {
                        DatePicker("Время", selection: morningBinding, displayedComponents: .hourAndMinute)
                    }
                    Toggle("Вечерняя рефлексия", isOn: $eveningEnabled)
                    if eveningEnabled {
                        DatePicker("Время", selection: eveningBinding, displayedComponents: .hourAndMinute)
                    }
                }
                Section {
                    SecureField("DeepSeek API-ключ (sk-…)", text: $apiKey)
                        .onChange(of: apiKey) { _, newValue in
                            KeychainService.save(key: "deepseekAPIKey", value: newValue)
                        }
                } header: {
                    Text("ИИ-агент")
                } footer: {
                    Text("Ключ хранится в связке ключей устройства.")
                }
            }
            .navigationTitle("Настройки")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .confirmationAction) {
                    Button("Готово") { dismiss() }
                }
            }
            .onAppear {
                apiKey = KeychainService.read(key: "deepseekAPIKey") ?? ""
            }
            .onDisappear {
                Task { await NotificationService.rescheduleFromDefaults(events: events) }
            }
        }
    }

    private var morningBinding: Binding<Date> {
        Binding(
            get: {
                Calendar.current.date(bySettingHour: morningMinutes / 60,
                                      minute: morningMinutes % 60,
                                      second: 0, of: Date()) ?? Date()
            },
            set: { newDate in
                let c = Calendar.current.dateComponents([.hour, .minute], from: newDate)
                morningMinutes = (c.hour ?? 8) * 60 + (c.minute ?? 30)
            }
        )
    }

    private var eveningBinding: Binding<Date> {
        Binding(
            get: {
                Calendar.current.date(bySettingHour: eveningMinutes / 60,
                                      minute: eveningMinutes % 60,
                                      second: 0, of: Date()) ?? Date()
            },
            set: { newDate in
                let c = Calendar.current.dateComponents([.hour, .minute], from: newDate)
                eveningMinutes = (c.hour ?? 21) * 60 + (c.minute ?? 0)
            }
        )
    }

    private func addCategory() {
        let name = newCategoryName.trimmingCharacters(in: .whitespaces)
        guard !name.isEmpty else { return }
        let order = (categories.map(\.sortOrder).max() ?? -1) + 1
        context.insert(Category(name: name, colorHex: "64748B", iconName: "tag", sortOrder: order))
        try? context.save()
        newCategoryName = ""
    }

    private func deleteCategories(at offsets: IndexSet) {
        for i in offsets {
            context.delete(categories[i])
        }
        try? context.save()
    }
}

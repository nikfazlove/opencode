import SwiftUI
import SwiftData

struct SettingsView: View {
    @Environment(\.dismiss) private var dismiss
    @Environment(\.modelContext) private var context
    @Query(sort: \Category.sortOrder) private var categories: [Category]

    @AppStorage("workHoursStart") private var workStart = "09:00"
    @AppStorage("workHoursEnd") private var workEnd = "18:00"
    @AppStorage("bufferMinutes") private var bufferMinutes = 15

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
        }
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

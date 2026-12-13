import SwiftUI
import SwiftData

struct RootTabView: View {
    @Environment(\.modelContext) private var context
    @Environment(\.scenePhase) private var scenePhase
    @Query(sort: \EventItem.startDate) private var events: [EventItem]
    @AppStorage("demoWeekSeeded") private var demoWeekSeeded = false
    @AppStorage("colorsV2Applied") private var colorsV2Applied = false
    @AppStorage("routinesSeeded") private var routinesSeeded = false

    @StateObject private var router = AppRouter.shared

    var body: some View {
        TabView(selection: $router.selectedTab) {
            CalendarView()
                .tag(0)
                .tabItem { Label("Календарь", systemImage: "calendar") }
            ChatView()
                .tag(1)
                .tabItem { Label("Чат", systemImage: "bubble.left.and.bubble.right") }
            TasksView()
                .tag(2)
                .tabItem { Label("Задачи", systemImage: "checklist") }
        }
        .task {
            seedIfNeeded()
            applyColorSchemeIfNeeded()
            seedDemoWeekIfNeeded()
            seedRoutinesIfNeeded()
            await NotificationService.rescheduleFromDefaults(events: events)
            handlePendingPrompt()
        }
        .onChange(of: scenePhase) { _, phase in
            if phase == .active {
                Task { await NotificationService.rescheduleFromDefaults(events: events) }
            }
        }
        .onChange(of: router.pendingChatPrompt) { _, _ in
            handlePendingPrompt()
        }
    }

    private func handlePendingPrompt() {
        guard let prompt = router.pendingChatPrompt else { return }
        router.pendingChatPrompt = nil
        let text: String
        switch prompt {
        case "morning":
            text = "Доброе утро! Готов распланировать день. Что сегодня в приоритете? И по еде — готовить сегодня или есть готовая?"
        case "evening":
            text = "Давай подведём итоги дня. Что удалось закрыть, а что перенесём на завтра?"
        default:
            return
        }
        context.insert(ChatMessage(role: "assistant", content: text))
        try? context.save()
    }

    private func seedIfNeeded() {
        let count = (try? context.fetchCount(FetchDescriptor<Category>())) ?? 0
        guard count == 0 else { return }
        for (i, c) in SeedData.categories.enumerated() {
            context.insert(Category(name: c.name, colorHex: c.colorHex, iconName: c.icon, sortOrder: i))
        }
        try? context.save()
    }

    /// Однократное обновление цветов категорий и выделение событий с женой.
    private func applyColorSchemeIfNeeded() {
        guard !colorsV2Applied else { return }
        let cats = (try? context.fetch(FetchDescriptor<Category>())) ?? []

        let newColors: [String: String] = [
            "Работа №1": "86EFAC",
            "Работа №2": "EF4444",
            "Работа №3": "38BDF8",
            "Зал": "9CA3AF",
            "Теннис": "8B5CF6"
        ]
        for c in cats {
            if let hex = newColors[c.name] { c.colorHex = hex }
        }

        let wifeCategory: Category
        if let existing = cats.first(where: { $0.name == "Жена" }) {
            existing.colorHex = "F472B6"
            wifeCategory = existing
        } else {
            let order = (cats.map(\.sortOrder).max() ?? -1) + 1
            let created = Category(name: "Жена", colorHex: "F472B6", iconName: "heart", sortOrder: order)
            context.insert(created)
            wifeCategory = created
        }

        let events = (try? context.fetch(FetchDescriptor<EventItem>())) ?? []
        for e in events where e.title.lowercased().contains("жена") {
            e.category = wifeCategory
        }

        try? context.save()
        colorsV2Applied = true
    }

    private func seedDemoWeekIfNeeded() {
        guard !demoWeekSeeded else { return }
        let all = (try? context.fetch(FetchDescriptor<Category>(
            sortBy: [SortDescriptor(\Category.sortOrder)]
        ))) ?? []
        guard !all.isEmpty else { return }

        let thisWeek = Date().startOfWeek()
        let nextWeek = Calendar.current.date(byAdding: .day, value: 7, to: thisWeek) ?? thisWeek

        DemoSchedule.generate(context: context, categories: all, weekStart: thisWeek, isSprintWeek: true)
        DemoSchedule.generate(context: context, categories: all, weekStart: nextWeek, isSprintWeek: false)
        try? context.save()
        demoWeekSeeded = true
    }

    private func seedRoutinesIfNeeded() {
        guard !routinesSeeded else { return }
        routinesSeeded = true
        let count = (try? context.fetchCount(FetchDescriptor<Routine>())) ?? 0
        guard count == 0 else { return }
        let cats = (try? context.fetch(FetchDescriptor<Category>())) ?? []
        func cat(_ name: String) -> Category? { cats.first { $0.name == name } }

        let routines = [
            Routine(title: "Зал", category: cat("Зал"), durationMinutes: 75,
                    recurrence: "weekly:1,3", windowStartMinutes: 18 * 60, windowEndMinutes: 20 * 60),
            Routine(title: "Теннис", category: cat("Теннис"), durationMinutes: 120,
                    recurrence: "weekly:6", windowStartMinutes: 12 * 60, windowEndMinutes: 15 * 60),
            Routine(title: "Посуда", category: cat("Дом"), durationMinutes: 20,
                    recurrence: "weekly:1,2,3,4,5,6,7", windowStartMinutes: 21 * 60 + 30, windowEndMinutes: 22 * 60 + 30),
            Routine(title: "Стирка", category: cat("Дом"), durationMinutes: 10,
                    recurrence: "weekly:1,4", windowStartMinutes: 20 * 60, windowEndMinutes: 22 * 60),
            Routine(title: "Пылесос", category: cat("Дом"), durationMinutes: 30,
                    recurrence: "weekly:6", windowStartMinutes: 10 * 60, windowEndMinutes: 14 * 60),
            Routine(title: "Чтение", category: cat("Чтение"), durationMinutes: 60,
                    recurrence: "weekly:1,2,3,4,5", windowStartMinutes: 20 * 60, windowEndMinutes: 22 * 60)
        ]
        for r in routines { context.insert(r) }
        try? context.save()
    }
}

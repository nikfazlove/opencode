import SwiftUI

struct ChatView: View {
    var body: some View {
        NavigationStack {
            ContentUnavailableView(
                "Агент появится на этапе 2",
                systemImage: "bubble.left.and.bubble.right",
                description: Text("Здесь будет чат с ИИ-агентом: голосом и текстом вносите задачи, а он встраивает их в расписание.")
            )
            .navigationTitle("Чат")
        }
    }
}

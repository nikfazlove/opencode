import SwiftUI

/// Глобальный роутер приложения: выбранная вкладка и отложенный запрос в чат.
@MainActor
final class AppRouter: ObservableObject {
    static let shared = AppRouter()

    @Published var selectedTab: Int = 0
    /// "morning" / "evening" — запрос показать приглашение к брифингу в чате.
    @Published var pendingChatPrompt: String?

    private init() {}
}

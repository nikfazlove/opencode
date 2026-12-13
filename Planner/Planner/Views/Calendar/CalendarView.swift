import SwiftUI
import SwiftData

struct CalendarView: View {
    @Query(sort: \EventItem.startDate) private var events: [EventItem]
    @Environment(\.verticalSizeClass) private var verticalSizeClass

    @State private var selectedDate: Date = Date()
    @State private var weekStart: Date = Date().startOfWeek()
    @State private var showingEditor = false
    @State private var editorStart = Date()
    @State private var showingSettings = false
    @State private var editingEvent: EventItem?

    var body: some View {
        NavigationStack {
            Group {
                if isLandscape {
                    WeekGrid(weekStart: $weekStart, events: events, onTapEvent: { editingEvent = $0 })
                } else {
                    DayView(date: $selectedDate, events: events, onTapEvent: { editingEvent = $0 })
                }
            }
            .navigationTitle("Календарь")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .topBarLeading) {
                    Button("Сегодня") {
                        selectedDate = Date()
                        weekStart = Date().startOfWeek()
                    }
                }
                ToolbarItemGroup(placement: .topBarTrailing) {
                    Button { showingSettings = true } label: {
                        Image(systemName: "gearshape")
                    }
                    Button {
                        editorStart = selectedDate
                        showingEditor = true
                    } label: {
                        Image(systemName: "plus")
                    }
                }
            }
            .sheet(isPresented: $showingEditor) {
                EventEditorView(startDate: editorStart)
            }
            .sheet(item: $editingEvent) { event in
                EventEditorView(event: event)
            }
            .sheet(isPresented: $showingSettings) {
                SettingsView()
            }
        }
    }

    private var isLandscape: Bool {
        verticalSizeClass == .compact
    }
}

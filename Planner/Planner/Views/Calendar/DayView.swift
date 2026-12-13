import SwiftUI
import SwiftData

/// Один день: шапка с датой + прокручиваемая часовая лента.
struct DayView: View {
    @Binding var date: Date
    let events: [EventItem]
    let onTapEvent: (EventItem) -> Void

    private let dayStartHour = 7
    private let dayEndHour = 23
    private let hourHeight: CGFloat = 60
    private let timeColumnWidth: CGFloat = 52

    var body: some View {
        ScrollView {
            HStack(alignment: .top, spacing: 0) {
                TimeGutter(dayStartHour: dayStartHour,
                           dayEndHour: dayEndHour,
                           hourHeight: hourHeight,
                           width: timeColumnWidth)
                DayColumn(day: date,
                          events: dayEvents,
                          dayStartHour: dayStartHour,
                          dayEndHour: dayEndHour,
                          hourHeight: hourHeight,
                          onTapEvent: onTapEvent)
            }
            .frame(height: CGFloat(dayEndHour - dayStartHour) * hourHeight, alignment: .top)
        }
        .scrollIndicators(.visible)
        .safeAreaInset(edge: .top, spacing: 0) { header }
    }

    private var header: some View {
        HStack {
            Button {
                date = Calendar.current.date(byAdding: .day, value: -1, to: date) ?? date
            } label: {
                Image(systemName: "chevron.left")
            }
            Spacer()
            VStack(spacing: 2) {
                Text(date.weekdayLong).font(.headline)
                Text(date.dateMedium).font(.caption).foregroundStyle(.secondary)
            }
            Spacer()
            Button {
                date = Calendar.current.date(byAdding: .day, value: 1, to: date) ?? date
            } label: {
                Image(systemName: "chevron.right")
            }
        }
        .padding(.horizontal)
        .padding(.vertical, 8)
        .background(.bar)
    }

    private var dayEvents: [EventItem] {
        let dayStart = Calendar.current.startOfDay(for: date)
        let dayEnd = Calendar.current.date(byAdding: .day, value: 1, to: dayStart) ?? date
        return events
            .filter { $0.startDate < dayEnd && $0.endDate > dayStart }
            .sorted { $0.startDate < $1.startDate }
    }
}

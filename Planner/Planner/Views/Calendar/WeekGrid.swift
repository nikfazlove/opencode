import SwiftUI
import SwiftData

struct WeekGrid: View {
    @Binding var weekStart: Date
    let events: [EventItem]
    let onTapEvent: (EventItem) -> Void

    private let dayStartHour = 7
    private let dayEndHour = 23
    private let hourHeight: CGFloat = 60
    private let timeColumnWidth: CGFloat = 52

    var body: some View {
        VStack(spacing: 0) {
            dayHeader
            ScrollView {
                HStack(alignment: .top, spacing: 0) {
                    TimeGutter(dayStartHour: dayStartHour,
                               dayEndHour: dayEndHour,
                               hourHeight: hourHeight,
                               width: timeColumnWidth)
                    ForEach(days, id: \.self) { day in
                        DayColumn(day: day,
                                  events: eventsFor(day),
                                  dayStartHour: dayStartHour,
                                  dayEndHour: dayEndHour,
                                  hourHeight: hourHeight,
                                  onTapEvent: onTapEvent)
                    }
                }
                .frame(height: CGFloat(dayEndHour - dayStartHour) * hourHeight, alignment: .top)
            }
            .scrollIndicators(.visible)
        }
        .safeAreaInset(edge: .top, spacing: 0) { weekHeader }
    }

    private var weekHeader: some View {
        HStack {
            Button {
                weekStart = Calendar.current.date(byAdding: .day, value: -7, to: weekStart) ?? weekStart
            } label: {
                Image(systemName: "chevron.left")
            }
            Spacer()
            VStack(spacing: 2) {
                Text(weekTitle).font(.headline)
                Text(yearTitle).font(.caption).foregroundStyle(.secondary)
            }
            Spacer()
            Button {
                weekStart = Calendar.current.date(byAdding: .day, value: 7, to: weekStart) ?? weekStart
            } label: {
                Image(systemName: "chevron.right")
            }
        }
        .padding(.horizontal)
        .padding(.vertical, 8)
        .background(.bar)
    }

    private var days: [Date] {
        (0..<7).map { Calendar.current.date(byAdding: .day, value: $0, to: weekStart) ?? weekStart }
    }

    private func eventsFor(_ day: Date) -> [EventItem] {
        let dayStart = Calendar.current.startOfDay(for: day)
        let dayEnd = Calendar.current.date(byAdding: .day, value: 1, to: dayStart) ?? day
        return events
            .filter { $0.startDate < dayEnd && $0.endDate > dayStart }
            .sorted { $0.startDate < $1.startDate }
    }

    private var dayHeader: some View {
        HStack(spacing: 0) {
            Color.clear.frame(width: timeColumnWidth, height: 1)
            ForEach(days, id: \.self) { day in
                VStack(spacing: 2) {
                    Text(weekdayShort(day))
                        .font(.caption)
                        .foregroundStyle(.secondary)
                    Text(dayNumber(day))
                        .font(.headline)
                }
                .frame(maxWidth: .infinity)
            }
        }
        .padding(.horizontal, 4)
        .padding(.bottom, 4)
    }

    private var weekTitle: String {
        guard let first = days.first, let last = days.last else { return "" }
        let df = DateFormatter()
        df.locale = Locale(identifier: "ru_RU")
        df.dateFormat = "d MMM"
        return "\(df.string(from: first)) – \(df.string(from: last))"
    }

    private var yearTitle: String {
        let df = DateFormatter()
        df.locale = Locale(identifier: "ru_RU")
        df.dateFormat = "yyyy"
        return df.string(from: weekStart)
    }

    private func weekdayShort(_ date: Date) -> String {
        let df = DateFormatter()
        df.locale = Locale(identifier: "ru_RU")
        df.dateFormat = "EEE"
        return df.string(from: date)
    }

    private func dayNumber(_ date: Date) -> String {
        let df = DateFormatter()
        df.dateFormat = "d"
        return df.string(from: date)
    }
}

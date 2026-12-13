import SwiftUI
import SwiftData

/// Вертикальная колонка с подписями часов.
struct TimeGutter: View {
    let dayStartHour: Int
    let dayEndHour: Int
    let hourHeight: CGFloat
    let width: CGFloat

    var body: some View {
        VStack(alignment: .trailing, spacing: 0) {
            ForEach(dayStartHour..<dayEndHour, id: \.self) { hour in
                Text("\(hour):00")
                    .font(.caption2)
                    .foregroundStyle(.secondary)
                    .frame(height: hourHeight, alignment: .top)
            }
        }
        .frame(width: width)
    }
}

private struct EventLayout: Identifiable {
    let event: EventItem
    let lane: Int       // колонка внутри группы перекрытий
    let laneCount: Int  // сколько колонок в группе
    var id: ObjectIdentifier { ObjectIdentifier(event) }
}

/// Колонка одного дня: часовая сетка + события, разложенные по дорожкам при пересечении.
struct DayColumn: View {
    let day: Date
    let events: [EventItem]
    let dayStartHour: Int
    let dayEndHour: Int
    let hourHeight: CGFloat
    let onTapEvent: (EventItem) -> Void

    var body: some View {
        GeometryReader { geo in
            let layout = Self.computeLayout(events)
            ZStack(alignment: .topLeading) {
                hourLines
                ForEach(layout) { item in
                    let lanes = CGFloat(max(item.laneCount, 1))
                    let laneWidth = geo.size.width / lanes
                    EventCell(event: item.event)
                        .frame(width: max(laneWidth - 1.5, 8),
                               height: height(for: item.event),
                               alignment: .top)
                        .contentShape(Rectangle())
                        .onTapGesture { onTapEvent(item.event) }
                        .offset(x: CGFloat(item.lane) * laneWidth,
                                y: yOffset(for: item.event))
                }
            }
            .frame(width: geo.size.width, height: totalHeight, alignment: .top)
        }
        .frame(height: totalHeight)
    }

    private var totalHeight: CGFloat {
        CGFloat(dayEndHour - dayStartHour) * hourHeight
    }

    private var hourLines: some View {
        ForEach(dayStartHour..<dayEndHour, id: \.self) { hour in
            Rectangle()
                .fill(Color.secondary.opacity(0.12))
                .frame(height: 1)
                .offset(y: CGFloat(hour - dayStartHour) * hourHeight)
                .frame(maxWidth: .infinity)
        }
    }

    private func yOffset(for event: EventItem) -> CGFloat {
        let clamped = max(event.startDate.minutesFromMidnight, dayStartHour * 60)
        return CGFloat(clamped - dayStartHour * 60) / 60 * hourHeight
    }

    private func height(for event: EventItem) -> CGFloat {
        let start = max(event.startDate.minutesFromMidnight, dayStartHour * 60)
        let end = min(event.endDate.minutesFromMidnight, dayEndHour * 60)
        let mins = max(end - start, 30)
        return CGFloat(mins) / 60 * hourHeight
    }

    /// Раскладывает события по дорожкам: пересекающиеся по времени — в соседние колонки.
    fileprivate static func computeLayout(_ events: [EventItem]) -> [EventLayout] {
        let sorted = events.sorted {
            if $0.startDate != $1.startDate { return $0.startDate < $1.startDate }
            let o0 = $0.category?.sortOrder ?? Int.max
            let o1 = $1.category?.sortOrder ?? Int.max
            if o0 != o1 { return o0 < o1 }
            return $0.title < $1.title
        }
        var result: [EventLayout] = []
        var cluster: [EventItem] = []
        var clusterEnd: Date = .distantPast

        func flush() {
            guard !cluster.isEmpty else { return }
            var laneEnds: [Date] = []
            var assigned: [(EventItem, Int)] = []
            for e in cluster {
                var lane = 0
                while lane < laneEnds.count && laneEnds[lane] > e.startDate {
                    lane += 1
                }
                if lane == laneEnds.count {
                    laneEnds.append(e.endDate)
                } else {
                    laneEnds[lane] = e.endDate
                }
                assigned.append((e, lane))
            }
            let laneCount = laneEnds.count
            for (e, lane) in assigned {
                result.append(EventLayout(event: e, lane: lane, laneCount: laneCount))
            }
            cluster = []
            clusterEnd = .distantPast
        }

        for e in sorted {
            if cluster.isEmpty {
                cluster = [e]
                clusterEnd = e.endDate
            } else if e.startDate < clusterEnd {
                cluster.append(e)
                clusterEnd = max(clusterEnd, e.endDate)
            } else {
                flush()
                cluster = [e]
                clusterEnd = e.endDate
            }
        }
        flush()
        return result
    }
}

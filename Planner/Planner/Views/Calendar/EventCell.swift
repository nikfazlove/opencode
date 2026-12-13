import SwiftUI
import SwiftData

struct EventCell: View {
    let event: EventItem

    var body: some View {
        VStack(alignment: .leading, spacing: 1) {
            Text(event.title)
                .font(.caption2)
                .fontWeight(.semibold)
                .lineLimit(2)
            Text(timeString)
                .font(.system(size: 9))
                .opacity(0.85)
        }
        .padding(4)
        .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .topLeading)
        .background(
            RoundedRectangle(cornerRadius: 6, style: .continuous)
                .fill(categoryColor.opacity(0.85))
        )
        .foregroundStyle(textColor)
        .overlay(alignment: .topTrailing) {
            if let note = event.note, !note.isEmpty {
                Image(systemName: "link")
                    .font(.system(size: 8, weight: .bold))
                    .padding(3)
                    .opacity(0.9)
            }
        }
    }

    private var categoryColor: Color {
        Color(hex: event.category?.colorHex ?? "64748B")
    }

    /// Чёрный текст на светлых категориях, белый — на тёмных.
    private var textColor: Color {
        let hex = event.category?.colorHex ?? "64748B"
        var rgb: UInt64 = 0
        Scanner(string: hex).scanHexInt64(&rgb)
        let r = Double((rgb >> 16) & 0xFF)
        let g = Double((rgb >> 8) & 0xFF)
        let b = Double(rgb & 0xFF)
        let luminance = (0.299 * r + 0.587 * g + 0.114 * b) / 255.0
        return luminance > 0.6 ? .black : .white
    }

    private var timeString: String {
        let df = DateFormatter()
        df.dateFormat = "HH:mm"
        return "\(df.string(from: event.startDate))–\(df.string(from: event.endDate))"
    }
}

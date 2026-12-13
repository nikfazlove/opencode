import Foundation

extension Calendar {
    static var isoMonday: Calendar {
        var c = Calendar(identifier: .iso8601)
        c.timeZone = .current
        c.firstWeekday = 2
        return c
    }
}

extension Date {
    /// Начало недели (понедельник 00:00).
    func startOfWeek() -> Date {
        let cal = Calendar.isoMonday
        let comps = cal.dateComponents([.yearForWeekOfYear, .weekOfYear], from: self)
        return cal.date(from: comps) ?? self
    }

    /// Минуты от полуночи (локальное время).
    var minutesFromMidnight: Int {
        let comps = Calendar.current.dateComponents([.hour, .minute], from: self)
        return (comps.hour ?? 0) * 60 + (comps.minute ?? 0)
    }

    var weekdayLong: String {
        let df = DateFormatter()
        df.locale = Locale(identifier: "ru_RU")
        df.dateFormat = "EEEE"
        return df.string(from: self).capitalized
    }

    var dateMedium: String {
        let df = DateFormatter()
        df.locale = Locale(identifier: "ru_RU")
        df.dateFormat = "d MMMM"
        return df.string(from: self)
    }
}

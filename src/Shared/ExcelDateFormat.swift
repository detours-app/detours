import Foundation

public enum ExcelDateFormat {
    public static func isDateFormat(id: Int, code: String?) -> Bool {
        if (14...22).contains(id) || (45...47).contains(id) {
            return true
        }
        guard let code else { return false }
        return codeShowsDate(code)
    }

    /// Looks for a date or time token in a format code, ignoring the parts that only decorate it:
    /// quoted literals, escaped characters, and the bracketed colour and condition sections.
    static func codeShowsDate(_ code: String) -> Bool {
        var inQuotes = false
        var inBrackets = false
        var escaped = false
        for character in code {
            if escaped {
                escaped = false
                continue
            }
            switch character {
            case "\\":
                escaped = true
            case "\"":
                inQuotes.toggle()
            case "[":
                inBrackets = true
            case "]":
                inBrackets = false
            case "y", "Y", "d", "D", "h", "H", "s", "S":
                // A lone `m` is left out on purpose: it means minutes as often as months, and a
                // format carrying a real date always carries a year or a day beside it.
                if !inQuotes && !inBrackets { return true }
            default:
                break
            }
        }
        return false
    }

    public static func dateText(serial: Double, uses1904: Bool) -> String? {
        let maximumExclusive = uses1904 ? 2_957_004.0 : 2_958_466.0
        guard serial.isFinite, serial >= 0, serial < maximumExclusive else { return nil }
        var days = serial
        if !uses1904, days < 60 {
            days += 1
        }
        let epoch = uses1904
            ? DateComponents(year: 1904, month: 1, day: 1)
            : DateComponents(year: 1899, month: 12, day: 30)

        var calendar = Calendar(identifier: .gregorian)
        guard let timeZone = TimeZone(identifier: "UTC") else { return nil }
        calendar.timeZone = timeZone
        guard let base = calendar.date(from: epoch) else { return nil }

        let whole = days.rounded(.down)
        let fraction = days - whole
        // Times are fractions of a day and carry float noise, so they are settled to the second.
        let seconds = (fraction * 86_400).rounded()
        guard let wholeDays = Int(exactly: whole),
              let moment = calendar.date(byAdding: .day, value: wholeDays, to: base) else {
            return nil
        }
        let stamp = moment.addingTimeInterval(seconds)
        guard (1...9_999).contains(calendar.component(.year, from: stamp)) else { return nil }

        let formatter = DateFormatter()
        formatter.calendar = calendar
        formatter.timeZone = timeZone
        formatter.locale = Locale(identifier: "en_US_POSIX")
        formatter.dateFormat = seconds > 0 ? "yyyy-MM-dd HH:mm:ss" : "yyyy-MM-dd"
        return formatter.string(from: stamp)
    }
}

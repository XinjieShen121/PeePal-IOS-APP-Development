import Foundation

/// Reads the daily hours PeePal stores as text, such as "9:00 AM - 5:00 PM" or "24 Hours".
/// Anything else (for example hours that differ by day) stays unread, so the app shows the
/// text as written and never guesses whether a place is open.
struct OpeningHours: Equatable {
    enum Status: Equatable {
        case alwaysOpen
        case open(until: Int)
        case closed(opensAt: Int)
    }

    /// Minutes after midnight. Equal values mean open all day.
    let opens: Int
    let closes: Int

    init(opens: Int, closes: Int) {
        self.opens = opens
        self.closes = closes
    }

    init?(_ text: String) {
        let clean = text.trimmingCharacters(in: .whitespacesAndNewlines).lowercased()
        if clean == "24 hours" || clean == "open 24 hours" {
            self.init(opens: 0, closes: 0)
            return
        }
        let parts = clean.replacingOccurrences(of: "–", with: "-").components(separatedBy: "-")
        guard parts.count == 2,
              let start = Self.minutes(parts[0]),
              let end = Self.minutes(parts[1]),
              start != end else { return nil }
        self.init(opens: start, closes: end)
    }

    private static func minutes(_ text: String) -> Int? {
        let clean = text.replacingOccurrences(of: ".", with: "").trimmingCharacters(in: .whitespaces)
        let isPM = clean.hasSuffix("pm")
        guard isPM || clean.hasSuffix("am") else { return nil }
        let numbers = clean.dropLast(2).trimmingCharacters(in: .whitespaces).components(separatedBy: ":")
        guard numbers.count <= 2,
              let hour = Int(numbers[0]), (1...12).contains(hour),
              let minute = numbers.count == 2 ? Int(numbers[1]) : 0, (0..<60).contains(minute) else { return nil }
        return (hour % 12 + (isPM ? 12 : 0)) * 60 + minute
    }

    func status(at date: Date = Date(), calendar: Calendar = .current) -> Status {
        guard opens != closes else { return .alwaysOpen }
        let parts = calendar.dateComponents([.hour, .minute], from: date)
        let now = (parts.hour ?? 0) * 60 + (parts.minute ?? 0)
        let isOpen = opens < closes
            ? (opens..<closes).contains(now)
            : now >= opens || now < closes // Open past midnight
        return isOpen ? .open(until: closes) : .closed(opensAt: opens)
    }

    /// "5 PM", "6:30 AM"
    static func clock(_ minutes: Int) -> String {
        let hour = minutes / 60 % 24, minute = minutes % 60
        let shown = hour % 12 == 0 ? 12 : hour % 12
        return (minute == 0 ? "\(shown)" : String(format: "%d:%02d", shown, minute)) + (hour < 12 ? " AM" : " PM")
    }

    /// The text form PeePal has always stored
    static func stored(opens: Date, closes: Date, calendar: Calendar = .current) -> String {
        func text(_ date: Date) -> String {
            let parts = calendar.dateComponents([.hour, .minute], from: date)
            let hour = parts.hour ?? 0
            return String(format: "%d:%02d %@", hour % 12 == 0 ? 12 : hour % 12, parts.minute ?? 0, hour < 12 ? "AM" : "PM")
        }
        return "\(text(opens)) - \(text(closes))"
    }

    static let allDay = "24 Hours"
    static let unknown = "Unknown Hours"
}

extension OpeningHours.Status {
    var isOpen: Bool {
        if case .closed = self { return false }
        return true
    }

    var text: String {
        switch self {
        case .alwaysOpen: return "Open 24 hours"
        case .open(let closes): return "Open until \(OpeningHours.clock(closes))"
        case .closed(let opens): return "Closed, opens \(OpeningHours.clock(opens))"
        }
    }
}

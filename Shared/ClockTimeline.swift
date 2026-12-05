import Foundation

/// A widget cannot run a clock of its own, so the Home widget is given one
/// entry for every minute and the system swaps them in on time.
enum ClockTimeline {
    /// Six hours of minutes per timeline.
    static let defaultCount = 360

    /// The start of the current minute, then each minute after it.
    static func minutes(from now: Date, count: Int = defaultCount, calendar: Calendar = .current) -> [Date] {
        let first = calendar.dateInterval(of: .minute, for: now)?.start ?? now
        return (0..<max(count, 1)).compactMap { calendar.date(byAdding: .minute, value: $0, to: first) }
    }

    /// When to ask for the next timeline: an hour before the entries run out,
    /// so a late reload does not leave the clock stopped.
    static func reloadDate(from now: Date, count: Int = defaultCount, calendar: Calendar = .current) -> Date {
        let last = minutes(from: now, count: count, calendar: calendar).last ?? now
        let early = last.addingTimeInterval(-3600)
        return early > now ? early : last
    }
}

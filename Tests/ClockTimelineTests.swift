import XCTest

final class ClockTimelineTests: XCTestCase {
    private var calendar: Calendar {
        var c = Calendar(identifier: .gregorian)
        c.timeZone = TimeZone(identifier: "UTC")!
        return c
    }

    private func date(_ h: Int, _ m: Int, _ s: Int) -> Date {
        calendar.date(from: DateComponents(year: 2026, month: 12, day: 4, hour: h, minute: m, second: s))!
    }

    func testFirstEntryIsTheStartOfTheCurrentMinute() {
        let dates = ClockTimeline.minutes(from: date(18, 21, 47), count: 3, calendar: calendar)
        XCTAssertEqual(dates.first, date(18, 21, 0))
    }

    func testEntriesAreOneMinuteApart() {
        let dates = ClockTimeline.minutes(from: date(18, 21, 47), count: 3, calendar: calendar)
        XCTAssertEqual(dates, [date(18, 21, 0), date(18, 22, 0), date(18, 23, 0)])
    }

    func testDefaultCoversSixHoursAndAsksForAReloadBeforeItRunsOut() {
        let now = date(23, 30, 10)
        let dates = ClockTimeline.minutes(from: now, calendar: calendar)
        XCTAssertEqual(dates.count, 360)
        let reload = ClockTimeline.reloadDate(from: now, calendar: calendar)
        XCTAssertGreaterThan(reload, now)
        XCTAssertLessThan(reload, dates.last!)
        XCTAssertEqual(dates.last!.timeIntervalSince(reload), 3600, accuracy: 61)
    }
}

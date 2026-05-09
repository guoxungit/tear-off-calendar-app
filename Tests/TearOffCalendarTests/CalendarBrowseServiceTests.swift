import XCTest

@testable import TearOffCalendar

final class CalendarBrowseServiceTests: XCTestCase {
    private let calendar = Calendar.appGregorian

    func testShiftMonthCrossesYearBoundary() {
        let service = CalendarBrowseService(calendar: calendar)
        let december = fixedDate(year: 2026, month: 12, day: 18)

        let january = service.shiftMonth(december, by: 1)

        XCTAssertEqual(january, fixedDate(year: 2027, month: 1, day: 1))
    }

    func testMonthGridPadsToWholeWeeks() {
        let service = CalendarBrowseService(calendar: calendar)
        let may = fixedDate(year: 2026, month: 5, day: 12)

        let grid = service.monthGrid(for: may)
        let actualDates = grid.compactMap { $0 }

        XCTAssertEqual(grid.count, 42)
        XCTAssertEqual(actualDates.first, fixedDate(year: 2026, month: 5, day: 1))
        XCTAssertEqual(actualDates.last, fixedDate(year: 2026, month: 5, day: 31))
    }

    func testMonthGridUsesSundayAsFirstWeekday() {
        let service = CalendarBrowseService(calendar: calendar)
        let may = fixedDate(year: 2026, month: 5, day: 1)

        let grid = service.monthGrid(for: may)
        let may9Index = grid.firstIndex { date in
            date.map { calendar.isDate($0, inSameDayAs: fixedDate(year: 2026, month: 5, day: 9)) } ?? false
        }

        XCTAssertEqual(may9Index, 13)
        XCTAssertEqual(calendar.component(.weekday, from: fixedDate(year: 2026, month: 5, day: 9)), 7)
        XCTAssertEqual(AppDateFormatting.weekday.string(from: fixedDate(year: 2026, month: 5, day: 9)), "星期六")
    }

    func testMonthsInYearReturnsTwelveMonthAnchors() {
        let service = CalendarBrowseService(calendar: calendar)
        let date = fixedDate(year: 2026, month: 8, day: 20)

        let months = service.monthsInYear(containing: date)

        XCTAssertEqual(months.count, 12)
        XCTAssertEqual(months.first, fixedDate(year: 2026, month: 1, day: 1))
        XCTAssertEqual(months.last, fixedDate(year: 2026, month: 12, day: 1))
    }

    private func fixedDate(year: Int, month: Int, day: Int) -> Date {
        var components = DateComponents()
        components.calendar = calendar
        components.timeZone = calendar.timeZone
        components.year = year
        components.month = month
        components.day = day
        components.hour = 12
        return components.date.map { calendar.startOfDay(for: $0) } ?? .distantPast
    }
}

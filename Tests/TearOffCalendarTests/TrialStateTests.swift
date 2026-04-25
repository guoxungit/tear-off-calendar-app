import XCTest

@testable import TearOffCalendar

final class TrialStateTests: XCTestCase {
    func testTrialRemainsActiveOnFifteenthDay() {
        let state = TrialState(
            firstLaunchAt: fixedDate(year: 2026, month: 4, day: 1),
            trialDays: 15,
            trialExpireAt: fixedDate(year: 2026, month: 4, day: 15)
        )

        XCTAssertTrue(state.isActive(on: fixedDate(year: 2026, month: 4, day: 15)))
        XCTAssertEqual(state.remainingDays(on: fixedDate(year: 2026, month: 4, day: 15)), 1)
    }

    func testTrialExpiresOnSixteenthDay() {
        let state = TrialState(
            firstLaunchAt: fixedDate(year: 2026, month: 4, day: 1),
            trialDays: 15,
            trialExpireAt: fixedDate(year: 2026, month: 4, day: 15)
        )

        XCTAssertFalse(state.isActive(on: fixedDate(year: 2026, month: 4, day: 16)))
        XCTAssertEqual(state.remainingDays(on: fixedDate(year: 2026, month: 4, day: 16)), 0)
    }

    private func fixedDate(year: Int, month: Int, day: Int) -> Date {
        var components = DateComponents()
        components.calendar = .appGregorian
        components.timeZone = Calendar.appGregorian.timeZone
        components.year = year
        components.month = month
        components.day = day
        components.hour = 12
        return components.date.map { Calendar.appGregorian.startOfDay(for: $0) } ?? .distantPast
    }
}

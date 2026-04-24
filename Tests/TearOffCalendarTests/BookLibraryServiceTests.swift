import XCTest

@testable import TearOffCalendar

@MainActor
final class BookLibraryServiceTests: XCTestCase {
    func testSelectBookRejectsLockedBook() throws {
        let service = BookLibraryService()
        let state = UserCalendarState(
            selectedBookSlug: DefaultBookSeed.freeBookSlug,
            trackingStartDate: fixedDate(year: 2026, month: 4, day: 24),
            calendar: .appGregorian
        )
        let lockedBook = DefaultBookSeed.defaults[1].makeModel()

        XCTAssertThrowsError(
            try service.selectBook(
                lockedBook,
                state: state,
                now: fixedDate(year: 2026, month: 4, day: 24)
            )
        )
    }

    func testRedeemRewardBookUnlocksWhenThresholdReached() throws {
        let service = BookLibraryService()
        let rewardBook = DefaultBookSeed.defaults[3].makeModel()
        let state = UserCalendarState(
            selectedBookSlug: DefaultBookSeed.freeBookSlug,
            trackingStartDate: fixedDate(year: 2026, month: 1, day: 1),
            completedPageCount: 90,
            activityBookProgress: 90,
            calendar: .appGregorian
        )

        try service.redeemRewardBook(
            rewardBook: rewardBook,
            state: state,
            now: fixedDate(year: 2026, month: 4, day: 24)
        )

        XCTAssertTrue(rewardBook.isUnlocked)
        XCTAssertFalse(rewardBook.isPurchased)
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

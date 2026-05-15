import XCTest

@testable import TearOffCalendar

@MainActor
final class ThemeAppearanceServiceTests: XCTestCase {
    func testNonMemberFallsBackToDefaultTheme() {
        let service = ThemeAppearanceService()
        let books = DefaultBookSeed.defaults.map { $0.makeModel() }
        let state = UserCalendarState(
            selectedBookSlug: "summer-garden",
            trackingStartDate: fixedDate(year: 2026, month: 4, day: 25),
            calendar: .appGregorian
        )

        let currentBook = service.currentBook(
            state: state,
            books: books,
            membershipSnapshot: .init(
                entitlement: .empty,
                currentDate: fixedDate(year: 2026, month: 4, day: 25)
            )
        )

        XCTAssertEqual(currentBook?.slug, DefaultBookSeed.freeBookSlug)
    }

    func testMemberCanSelectPremiumTheme() throws {
        let service = ThemeAppearanceService()
        let premiumBook = DefaultBookSeed.defaults[1].makeModel()
        let state = UserCalendarState(
            selectedBookSlug: DefaultBookSeed.freeBookSlug,
            trackingStartDate: fixedDate(year: 2026, month: 4, day: 25),
            calendar: .appGregorian
        )

        try service.selectBook(
            premiumBook,
            state: state,
            membershipSnapshot: .init(
                entitlement: MembershipEntitlement(
                    hasAccess: true,
                    source: .subscriptionYearly,
                    startAt: fixedDate(year: 2026, month: 4, day: 1),
                    expireAt: fixedDate(year: 2027, month: 4, day: 1),
                    lastVerifiedAt: fixedDate(year: 2026, month: 4, day: 25)
                ),
                currentDate: fixedDate(year: 2026, month: 4, day: 25)
            ),
            now: fixedDate(year: 2026, month: 4, day: 25)
        )

        XCTAssertEqual(state.selectedBookSlug, premiumBook.slug)
    }

    func testExpiredMemberCannotSelectPremiumTheme() {
        let service = ThemeAppearanceService()
        let premiumBook = DefaultBookSeed.defaults[1].makeModel()
        let state = UserCalendarState(
            selectedBookSlug: DefaultBookSeed.freeBookSlug,
            trackingStartDate: fixedDate(year: 2026, month: 4, day: 25),
            calendar: .appGregorian
        )
        let snapshot = MembershipAccessSnapshot(
            entitlement: MembershipEntitlement(
                hasAccess: true,
                source: .subscriptionYearly,
                startAt: fixedDate(year: 2026, month: 4, day: 1),
                expireAt: fixedDate(year: 2026, month: 4, day: 24),
                lastVerifiedAt: fixedDate(year: 2026, month: 4, day: 24)
            ),
            currentDate: fixedDate(year: 2026, month: 4, day: 25)
        )

        XCTAssertThrowsError(
            try service.selectBook(
                premiumBook,
                state: state,
                membershipSnapshot: snapshot,
                now: fixedDate(year: 2026, month: 4, day: 25)
            )
        ) { error in
            XCTAssertEqual(error as? ThemeAppearanceError, .themeRequiresMembership)
        }
        XCTAssertEqual(state.selectedBookSlug, DefaultBookSeed.freeBookSlug)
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

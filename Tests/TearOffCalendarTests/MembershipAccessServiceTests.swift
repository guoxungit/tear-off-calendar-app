import XCTest

@testable import TearOffCalendar

final class MembershipAccessServiceTests: XCTestCase {
    func testFreeUserCanUseBasicTodayTearAndCalendarView() {
        let service = MembershipAccessService(calendar: .appGregorian)
        let currentDate = fixedDate(year: 2026, month: 4, day: 25)
        let snapshot = service.makeSnapshot(
            entitlement: .empty,
            currentDate: currentDate
        )

        XCTAssertTrue(service.canUseTodayTear(snapshot: snapshot))
        XCTAssertTrue(service.canUseCalendarView(snapshot: snapshot))
        XCTAssertTrue(service.canUseEnhancedDateContent(snapshot: snapshot))
        XCTAssertTrue(service.canUseReminder(snapshot: snapshot))
        XCTAssertFalse(service.shouldShowPaywall(for: .calendarView, snapshot: snapshot))
    }

    func testMemberHasFullAccess() {
        let service = MembershipAccessService(calendar: .appGregorian)
        let snapshot = service.makeSnapshot(
            entitlement: MembershipEntitlement(
                hasAccess: true,
                source: .subscriptionYearly,
                startAt: fixedDate(year: 2026, month: 4, day: 1),
                expireAt: fixedDate(year: 2027, month: 4, day: 1),
                lastVerifiedAt: fixedDate(year: 2026, month: 4, day: 25)
            ),
            currentDate: fixedDate(year: 2026, month: 4, day: 25)
        )

        XCTAssertTrue(service.hasFullAccess(snapshot: snapshot))
        XCTAssertTrue(service.canUseCalendarView(snapshot: snapshot))
        XCTAssertTrue(service.canUseCatchUpTear(snapshot: snapshot))
    }

    func testExpiredMemberDoesNotHaveFullAccess() {
        let service = MembershipAccessService(calendar: .appGregorian)
        let snapshot = service.makeSnapshot(
            entitlement: MembershipEntitlement(
                hasAccess: true,
                source: .subscriptionYearly,
                startAt: fixedDate(year: 2026, month: 4, day: 1),
                expireAt: fixedDate(year: 2026, month: 4, day: 24),
                lastVerifiedAt: fixedDate(year: 2026, month: 4, day: 24)
            ),
            currentDate: fixedDate(year: 2026, month: 4, day: 25)
        )

        XCTAssertFalse(service.hasFullAccess(snapshot: snapshot))
        XCTAssertFalse(service.canUseCatchUpTear(snapshot: snapshot))
        XCTAssertFalse(service.canUseAnniversary(snapshot: snapshot))
        XCTAssertTrue(service.shouldShowPaywall(for: .anniversary, snapshot: snapshot))
    }

    func testFreeUserCanUseBasicFeaturesWithoutIntroductoryOffer() {
        let service = MembershipAccessService(calendar: .appGregorian)
        let snapshot = service.makeSnapshot(
            entitlement: .empty,
            currentDate: fixedDate(year: 2026, month: 4, day: 16)
        )

        XCTAssertTrue(service.canUseTodayTear(snapshot: snapshot))
        XCTAssertTrue(service.canUseCalendarView(snapshot: snapshot))
        XCTAssertTrue(service.canUseEnhancedDateContent(snapshot: snapshot))
        XCTAssertFalse(service.shouldShowPaywall(for: .basicTodayTear, snapshot: snapshot))
    }

    func testFreeUserCannotUseProOnlyFeatures() {
        let service = MembershipAccessService(calendar: .appGregorian)
        let snapshot = service.makeSnapshot(
            entitlement: .empty,
            currentDate: fixedDate(year: 2026, month: 4, day: 20)
        )

        XCTAssertFalse(service.canUseCatchUpTear(snapshot: snapshot))
        XCTAssertFalse(service.canUseAnniversary(snapshot: snapshot))
        XCTAssertFalse(service.canUseTextAssistant(snapshot: snapshot))
        XCTAssertTrue(service.shouldShowPaywall(for: .textAssistant, snapshot: snapshot))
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

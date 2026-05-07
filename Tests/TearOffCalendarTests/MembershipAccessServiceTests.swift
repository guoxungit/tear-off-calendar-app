import XCTest

@testable import TearOffCalendar

final class MembershipAccessServiceTests: XCTestCase {
    func testTrialUserCanUseBasicTodayTearAndCalendarView() {
        let service = MembershipAccessService(calendar: .appGregorian)
        let currentDate = fixedDate(year: 2026, month: 4, day: 25)
        let trialState = TrialState(
            firstLaunchAt: fixedDate(year: 2026, month: 4, day: 20),
            trialDays: 15,
            trialExpireAt: fixedDate(year: 2026, month: 5, day: 4)
        )
        let snapshot = service.makeSnapshot(
            entitlement: .empty,
            trialState: trialState,
            currentDate: currentDate
        )

        XCTAssertTrue(service.canUseTodayTear(snapshot: snapshot))
        XCTAssertTrue(service.canUseCalendarView(snapshot: snapshot))
        XCTAssertTrue(service.canUseEnhancedDateContent(snapshot: snapshot))
        XCTAssertFalse(service.shouldShowPaywall(for: .calendarView, snapshot: snapshot))
    }

    func testMemberHasFullAccessEvenAfterTrialEnds() {
        let service = MembershipAccessService(calendar: .appGregorian)
        let snapshot = service.makeSnapshot(
            entitlement: MembershipEntitlement(
                hasAccess: true,
                source: .subscriptionYearly,
                startAt: fixedDate(year: 2026, month: 4, day: 1),
                expireAt: fixedDate(year: 2027, month: 4, day: 1),
                lastVerifiedAt: fixedDate(year: 2026, month: 4, day: 25)
            ),
            trialState: TrialState(
                firstLaunchAt: fixedDate(year: 2026, month: 4, day: 1),
                trialDays: 15,
                trialExpireAt: fixedDate(year: 2026, month: 4, day: 15)
            ),
            currentDate: fixedDate(year: 2026, month: 4, day: 25)
        )

        XCTAssertTrue(service.hasFullAccess(snapshot: snapshot))
        XCTAssertTrue(service.canUseCalendarView(snapshot: snapshot))
        XCTAssertTrue(service.canUseCatchUpTear(snapshot: snapshot))
    }

    func testTrialExpiresOnDaySixteenAndLocksTodayTear() {
        let service = MembershipAccessService(calendar: .appGregorian)
        let snapshot = service.makeSnapshot(
            entitlement: .empty,
            trialState: TrialState(
                firstLaunchAt: fixedDate(year: 2026, month: 4, day: 1),
                trialDays: 15,
                trialExpireAt: fixedDate(year: 2026, month: 4, day: 15)
            ),
            currentDate: fixedDate(year: 2026, month: 4, day: 16)
        )

        XCTAssertFalse(service.canUseTodayTear(snapshot: snapshot))
        XCTAssertFalse(service.isTrialActive(snapshot: snapshot))
        XCTAssertTrue(service.shouldShowPaywall(for: .basicTodayTear, snapshot: snapshot))
    }

    func testTrialUserCannotUseCatchUpAnniversaryOrEnhancedContent() {
        let service = MembershipAccessService(calendar: .appGregorian)
        let snapshot = service.makeSnapshot(
            entitlement: .empty,
            trialState: TrialState(
                firstLaunchAt: fixedDate(year: 2026, month: 4, day: 10),
                trialDays: 15,
                trialExpireAt: fixedDate(year: 2026, month: 4, day: 24)
            ),
            currentDate: fixedDate(year: 2026, month: 4, day: 20)
        )

        XCTAssertFalse(service.canUseCatchUpTear(snapshot: snapshot))
        XCTAssertFalse(service.canUseAnniversary(snapshot: snapshot))
        XCTAssertFalse(service.canUseTextAssistant(snapshot: snapshot))
        XCTAssertTrue(service.shouldShowPaywall(for: .textAssistant, snapshot: snapshot))
        XCTAssertTrue(service.canUseEnhancedDateContent(snapshot: snapshot))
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

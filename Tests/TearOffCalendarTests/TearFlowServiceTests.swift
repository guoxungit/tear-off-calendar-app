import XCTest

@testable import TearOffCalendar

final class TearFlowServiceTests: XCTestCase {
    private let calendar = Calendar.appGregorian

    func testInitialUserCanTearTrackingStartDate() {
        let service = TearFlowService(calendar: calendar)
        let today = fixedDate(year: 2026, month: 4, day: 24)
        let state = UserCalendarState(
            selectedBookSlug: DefaultBookSeed.freeBookSlug,
            trackingStartDate: today,
            calendar: calendar
        )

        let snapshot = service.makeSnapshot(currentDate: today, state: state)

        XCTAssertEqual(snapshot.status, .pendingToday)
        XCTAssertEqual(snapshot.currentPageDate, today)
        XCTAssertEqual(snapshot.pendingCount, 1)
        XCTAssertTrue(snapshot.canTear)
    }

    func testInitialCompletionReportsOneCompletedPage() throws {
        let service = TearFlowService(calendar: calendar)
        let today = fixedDate(year: 2026, month: 4, day: 24)
        let state = UserCalendarState(
            selectedBookSlug: DefaultBookSeed.freeBookSlug,
            trackingStartDate: today,
            calendar: calendar
        )

        let completion = try service.completeNextPage(
            state: state,
            currentDate: today,
            existingDayKeys: [],
            tornAt: today
        )

        XCTAssertTrue(completion.isCompletingToday)
        XCTAssertEqual(completion.completedPageCount, 1)
        XCTAssertEqual(state.completedPageCount, 1)
    }

    func testCatchUpSnapshotStartsFromFirstMissingDate() {
        let service = TearFlowService(calendar: calendar)
        let today = fixedDate(year: 2026, month: 4, day: 24)
        let state = UserCalendarState(
            selectedBookSlug: DefaultBookSeed.freeBookSlug,
            trackingStartDate: fixedDate(year: 2026, month: 4, day: 20),
            lastTearOffDate: fixedDate(year: 2026, month: 4, day: 21),
            completedPageCount: 2,
            activityBookProgress: 2,
            calendar: calendar
        )

        let snapshot = service.makeSnapshot(currentDate: today, state: state)

        XCTAssertEqual(snapshot.status, .catchUp)
        XCTAssertEqual(snapshot.currentPageDate, fixedDate(year: 2026, month: 4, day: 22))
        XCTAssertEqual(snapshot.pendingCount, 3)
        XCTAssertTrue(snapshot.canTear)
    }

    func testCompletingCatchUpPagesAdvancesUntilToday() throws {
        let service = TearFlowService(calendar: calendar)
        let today = fixedDate(year: 2026, month: 4, day: 24)
        let state = UserCalendarState(
            selectedBookSlug: DefaultBookSeed.freeBookSlug,
            trackingStartDate: fixedDate(year: 2026, month: 4, day: 20),
            lastTearOffDate: fixedDate(year: 2026, month: 4, day: 21),
            completedPageCount: 2,
            activityBookProgress: 2,
            calendar: calendar
        )
        var existingKeys: Set<String> = []

        let first = try service.completeNextPage(
            state: state,
            currentDate: today,
            existingDayKeys: existingKeys,
            tornAt: today
        )
        existingKeys.insert(first.dayKey)

        let second = try service.completeNextPage(
            state: state,
            currentDate: today,
            existingDayKeys: existingKeys,
            tornAt: today
        )
        existingKeys.insert(second.dayKey)

        let final = try service.completeNextPage(
            state: state,
            currentDate: today,
            existingDayKeys: existingKeys,
            tornAt: today
        )

        XCTAssertEqual(first.pageDate, fixedDate(year: 2026, month: 4, day: 22))
        XCTAssertEqual(first.source, .catchUp)
        XCTAssertEqual(second.pageDate, fixedDate(year: 2026, month: 4, day: 23))
        XCTAssertEqual(second.source, .catchUp)
        XCTAssertEqual(final.pageDate, today)
        XCTAssertEqual(final.source, .today)
        XCTAssertTrue(final.isCompletingToday)
        XCTAssertEqual(final.remainingPendingCount, 0)
        XCTAssertEqual(state.lastTearOffDate, today)
        XCTAssertEqual(state.completedPageCount, 5)
        XCTAssertEqual(state.activityBookProgress, 5)
    }

    func testCompletedTodayCannotTearAgain() {
        let service = TearFlowService(calendar: calendar)
        let today = fixedDate(year: 2026, month: 4, day: 24)
        let state = UserCalendarState(
            selectedBookSlug: DefaultBookSeed.freeBookSlug,
            trackingStartDate: today,
            lastTearOffDate: today,
            completedPageCount: 1,
            activityBookProgress: 1,
            calendar: calendar
        )

        let snapshot = service.makeSnapshot(currentDate: today, state: state)

        XCTAssertEqual(snapshot.status, .completedToday)
        XCTAssertNil(snapshot.currentPageDate)
        XCTAssertFalse(snapshot.canTear)
        XCTAssertThrowsError(
            try service.completeNextPage(
                state: state,
                currentDate: today,
                existingDayKeys: [CalendarDay.dayKey(for: today, calendar: calendar)],
                tornAt: today
            )
        )
    }

    func testFutureTrackingStartCannotEnterTearState() {
        let service = TearFlowService(calendar: calendar)
        let today = fixedDate(year: 2026, month: 4, day: 24)
        let state = UserCalendarState(
            selectedBookSlug: DefaultBookSeed.freeBookSlug,
            trackingStartDate: fixedDate(year: 2026, month: 4, day: 25),
            calendar: calendar
        )

        let snapshot = service.makeSnapshot(currentDate: today, state: state)

        XCTAssertEqual(snapshot.status, .idle)
        XCTAssertNil(snapshot.currentPageDate)
        XCTAssertFalse(snapshot.canTear)
    }

    func testDuplicateRecordPreventsRepeatedTear() {
        let service = TearFlowService(calendar: calendar)
        let today = fixedDate(year: 2026, month: 4, day: 24)
        let state = UserCalendarState(
            selectedBookSlug: DefaultBookSeed.freeBookSlug,
            trackingStartDate: today,
            calendar: calendar
        )
        let duplicateKey = CalendarDay.dayKey(for: today, calendar: calendar)

        XCTAssertThrowsError(
            try service.completeNextPage(
                state: state,
                currentDate: today,
                existingDayKeys: [duplicateKey],
                tornAt: today
            )
        )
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

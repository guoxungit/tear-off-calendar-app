import SwiftData
import XCTest

@testable import TearOffCalendar

@MainActor
final class CalendarFoundationTests: XCTestCase {
    func testAppDependenciesRefreshesCurrentDateWhenProviderCrossesDay() {
        let provider = MutableDateProvider(currentNow: fixedDate(year: 2026, month: 5, day: 4))
        let dependencies = AppDependencies(dateProvider: provider)

        XCTAssertEqual(dependencies.currentDate, fixedDate(year: 2026, month: 5, day: 4))

        provider.currentNow = fixedDate(year: 2026, month: 5, day: 5)

        XCTAssertTrue(dependencies.refreshCurrentDate())
        XCTAssertEqual(dependencies.currentDate, fixedDate(year: 2026, month: 5, day: 5))
    }

    func testAppDependenciesKeepsCurrentDateStableWithinSameDay() {
        let provider = MutableDateProvider(currentNow: fixedDate(year: 2026, month: 5, day: 4))
        let dependencies = AppDependencies(dateProvider: provider)

        provider.currentNow = Calendar.appGregorian.date(
            bySettingHour: 23,
            minute: 30,
            second: 0,
            of: fixedDate(year: 2026, month: 5, day: 4)
        ) ?? fixedDate(year: 2026, month: 5, day: 4)

        XCTAssertFalse(dependencies.refreshCurrentDate())
        XCTAssertEqual(dependencies.currentDate, fixedDate(year: 2026, month: 5, day: 4))
    }

    func testModelContainerFactoryCreatesApplicationSupportDirectory() throws {
        let root = FileManager.default.temporaryDirectory
            .appendingPathComponent("tear-off-calendar-\(UUID().uuidString)", isDirectory: true)
        let supportDirectory = root.appendingPathComponent("Application Support", isDirectory: true)

        XCTAssertFalse(FileManager.default.fileExists(atPath: supportDirectory.path))

        try AppModelContainerFactory.ensureApplicationSupportDirectoryExists(
            applicationSupportDirectory: supportDirectory
        )

        var isDirectory: ObjCBool = false
        XCTAssertTrue(FileManager.default.fileExists(atPath: supportDirectory.path, isDirectory: &isDirectory))
        XCTAssertTrue(isDirectory.boolValue)

        try? FileManager.default.removeItem(at: root)
    }

    func testModelContainerFactoryMarksFallbackAsReadOnly() throws {
        let result = AppModelContainerFactory.make(
            persistentContainerProvider: {
                throw CocoaError(.fileWriteNoPermission)
            },
            fallbackContainerProvider: {
                try AppModelContainerFactory.makeContainer(isStoredInMemoryOnly: true)
            }
        )

        XCTAssertEqual(result.storageMode, .volatileReadOnly)
        XCTAssertFalse(result.allowsUserWrites)
        XCTAssertTrue(result.warningMessage?.contains("只读保护模式") == true)
    }

    func testBootstrapSeedsDefaultBooksAndState() throws {
        let container = try makeInMemoryContainer()
        let context = container.mainContext
        let bootstrapper = CalendarBootstrapper(calendar: .appGregorian)
        let now = fixedDate(year: 2026, month: 4, day: 23)

        try bootstrapper.bootstrapIfNeeded(modelContext: context, now: now)

        let books = try context.fetch(FetchDescriptor<CalendarBook>(sortBy: [SortDescriptor(\.sortOrder)]))
        let state = try fetchSingletonState(in: context)

        XCTAssertEqual(books.count, 4)
        XCTAssertEqual(books.first?.slug, DefaultBookSeed.freeBookSlug)
        XCTAssertEqual(state.selectedBookSlug, DefaultBookSeed.freeBookSlug)
        XCTAssertEqual(state.trackingStartDate, now)
        XCTAssertNil(state.lastTearOffDate)
        XCTAssertEqual(state.completedPageCount, 0)
        XCTAssertEqual(state.activityBookProgress, 0)
    }

    func testBootstrapIsIdempotent() throws {
        let container = try makeInMemoryContainer()
        let context = container.mainContext
        let bootstrapper = CalendarBootstrapper(calendar: .appGregorian)
        let now = fixedDate(year: 2026, month: 4, day: 23)

        try bootstrapper.bootstrapIfNeeded(modelContext: context, now: now)
        try bootstrapper.bootstrapIfNeeded(modelContext: context, now: now)

        let books = try context.fetch(FetchDescriptor<CalendarBook>())
        let states = try context.fetch(FetchDescriptor<UserCalendarState>())

        XCTAssertEqual(books.count, 4)
        XCTAssertEqual(states.count, 1)
    }

    func testSnapshotReportsCurrentBookAndTodayCompletion() {
        let now = fixedDate(year: 2026, month: 4, day: 23)
        let service = CalendarStateQueryService(calendar: .appGregorian)
        let books = DefaultBookSeed.defaults.map { $0.makeModel() }
        let state = UserCalendarState(
            selectedBookSlug: "summer-garden",
            trackingStartDate: fixedDate(year: 2026, month: 4, day: 20),
            lastTearOffDate: now,
            completedPageCount: 12,
            activityBookProgress: 12,
            calendar: .appGregorian
        )

        let snapshot = service.makeSnapshot(
            currentDate: now,
            state: state,
            books: books
        )

        XCTAssertEqual(snapshot.currentBookTitle, "夏日主题")
        XCTAssertEqual(snapshot.lastTearOffDate, now)
        XCTAssertEqual(snapshot.pendingTearCount, 0)
        XCTAssertTrue(snapshot.isTodayCompleted)
        XCTAssertEqual(snapshot.completedPageCount, 12)
        XCTAssertEqual(snapshot.activityBookProgress, 12)
    }

    func testPendingTearCountMatchesCatchUpScenarios() {
        let service = CalendarStateQueryService(calendar: .appGregorian)
        let today = fixedDate(year: 2026, month: 4, day: 23)

        XCTAssertEqual(
            service.pendingTearCount(
                trackingStartDate: today,
                lastTearOffDate: nil,
                currentDate: today
            ),
            1
        )

        XCTAssertEqual(
            service.pendingTearCount(
                trackingStartDate: fixedDate(year: 2026, month: 4, day: 20),
                lastTearOffDate: fixedDate(year: 2026, month: 4, day: 22),
                currentDate: today
            ),
            1
        )

        XCTAssertEqual(
            service.pendingTearCount(
                trackingStartDate: fixedDate(year: 2026, month: 4, day: 18),
                lastTearOffDate: fixedDate(year: 2026, month: 4, day: 20),
                currentDate: today
            ),
            3
        )
    }

    func testCompletedTearRangeDoesNotMarkDatesBeforeTrackingStart() {
        let service = CalendarStateQueryService(calendar: .appGregorian)
        let trackingStartDate = fixedDate(year: 2026, month: 5, day: 2)
        let lastTearOffDate = fixedDate(year: 2026, month: 5, day: 2)

        XCTAssertFalse(
            service.isDateInCompletedTearRange(
                fixedDate(year: 2026, month: 5, day: 1),
                trackingStartDate: trackingStartDate,
                lastTearOffDate: lastTearOffDate
            )
        )
        XCTAssertFalse(
            service.isDateInCompletedTearRange(
                fixedDate(year: 2026, month: 4, day: 30),
                trackingStartDate: trackingStartDate,
                lastTearOffDate: lastTearOffDate
            )
        )
        XCTAssertTrue(
            service.isDateInCompletedTearRange(
                trackingStartDate,
                trackingStartDate: trackingStartDate,
                lastTearOffDate: lastTearOffDate
            )
        )
    }

    private func makeInMemoryContainer() throws -> ModelContainer {
        let schema = Schema([
            CalendarBook.self,
            UserCalendarState.self,
            TearPageRecord.self,
            Anniversary.self
        ])
        let configuration = ModelConfiguration(schema: schema, isStoredInMemoryOnly: true)
        return try ModelContainer(for: schema, configurations: [configuration])
    }

    private func fetchSingletonState(in context: ModelContext) throws -> UserCalendarState {
        guard let state = try context.fetch(FetchDescriptor<UserCalendarState>()).first else {
            XCTFail("Expected seeded user state")
            throw TestFailure.missingState
        }

        return state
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

private enum TestFailure: Error {
    case missingState
}

private final class MutableDateProvider: DateProviding {
    var currentNow: Date

    init(currentNow: Date) {
        self.currentNow = currentNow
    }

    func now() -> Date {
        currentNow
    }
}

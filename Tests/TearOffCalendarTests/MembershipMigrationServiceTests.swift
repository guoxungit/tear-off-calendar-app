import SwiftData
import XCTest

@testable import TearOffCalendar

@MainActor
final class MembershipMigrationServiceTests: XCTestCase {
    func testLegacyPurchasedThemeGrantsCompensationMembership() throws {
        let defaults = UserDefaults(suiteName: #function)!
        defaults.removePersistentDomain(forName: #function)
        let service = MembershipMigrationService(defaults: defaults)
        let preferencesStore = AppPreferencesStore(defaults: defaults)
        let container = try makeInMemoryContainer()
        let context = container.mainContext
        let now = fixedDate(year: 2026, month: 4, day: 25)

        let purchasedTheme = DefaultBookSeed.defaults[1].makeModel()
        purchasedTheme.isPurchased = true
        purchasedTheme.isUnlocked = true
        context.insert(purchasedTheme)
        try context.save()

        let migrated = try service.migrateIfNeeded(
            modelContext: context,
            preferencesStore: preferencesStore,
            now: now
        )

        XCTAssertTrue(migrated)
        XCTAssertEqual(preferencesStore.membershipEntitlement.source, .legacyCompensation)
        XCTAssertTrue(preferencesStore.membershipEntitlement.isActive(on: now))
    }

    func testUnlockedOnlyLegacyThemeDoesNotGrantCompensationMembership() throws {
        let defaults = UserDefaults(suiteName: #function)!
        defaults.removePersistentDomain(forName: #function)
        let service = MembershipMigrationService(defaults: defaults)
        let preferencesStore = AppPreferencesStore(defaults: defaults)
        let container = try makeInMemoryContainer()
        let context = container.mainContext
        let now = fixedDate(year: 2026, month: 4, day: 25)

        let unlockedTheme = DefaultBookSeed.defaults[1].makeModel()
        unlockedTheme.isPurchased = false
        unlockedTheme.isUnlocked = true
        context.insert(unlockedTheme)
        try context.save()

        let migrated = try service.migrateIfNeeded(
            modelContext: context,
            preferencesStore: preferencesStore,
            now: now
        )

        XCTAssertFalse(migrated)
        XCTAssertFalse(preferencesStore.membershipEntitlement.hasAccess)
    }

    private func makeInMemoryContainer() throws -> ModelContainer {
        let schema = Schema([CalendarBook.self, UserCalendarState.self, TearPageRecord.self, Anniversary.self])
        return try ModelContainer(for: schema, configurations: [ModelConfiguration(schema: schema, isStoredInMemoryOnly: true)])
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

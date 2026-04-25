import XCTest

@testable import TearOffCalendar

@MainActor
final class MembershipStoreTests: XCTestCase {
    func testRestorePurchasesUpdatesEntitlementFromEntitlementRecords() async {
        let defaults = UserDefaults(suiteName: #function)!
        defaults.removePersistentDomain(forName: #function)
        let preferencesStore = AppPreferencesStore(defaults: defaults)
        let now = fixedDate(year: 2026, month: 4, day: 25)
        let store = MembershipStore(
            loadProducts: { _ in [] },
            syncPurchases: {},
            fetchEntitlementRecords: {
                [
                    .init(
                        productID: "membership_yearly",
                        purchaseDate: self.fixedDate(year: 2026, month: 4, day: 20),
                        expirationDate: self.fixedDate(year: 2027, month: 4, day: 20)
                    )
                ]
            }
        )

        let restored = await store.restorePurchases(now: now, preferencesStore: preferencesStore)

        XCTAssertTrue(restored)
        XCTAssertEqual(preferencesStore.membershipEntitlement.source, .subscriptionYearly)
        XCTAssertEqual(preferencesStore.membershipEntitlement.expireAt, fixedDate(year: 2027, month: 4, day: 20))
    }

    func testRefreshEntitlementClearsExpiredSubscriptionSnapshotWithoutRecords() async {
        let defaults = UserDefaults(suiteName: #function)!
        defaults.removePersistentDomain(forName: #function)
        let preferencesStore = AppPreferencesStore(defaults: defaults)
        preferencesStore.updateMembershipEntitlement(
            MembershipEntitlement(
                hasAccess: true,
                source: .subscriptionMonthly,
                startAt: fixedDate(year: 2026, month: 4, day: 1),
                expireAt: fixedDate(year: 2026, month: 5, day: 1),
                lastVerifiedAt: fixedDate(year: 2026, month: 4, day: 1)
            )
        )

        let store = MembershipStore(
            loadProducts: { _ in [] },
            syncPurchases: {},
            fetchEntitlementRecords: { [] }
        )

        await store.refreshEntitlement(
            now: fixedDate(year: 2026, month: 6, day: 1),
            preferencesStore: preferencesStore
        )

        XCTAssertEqual(preferencesStore.membershipEntitlement, .empty)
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

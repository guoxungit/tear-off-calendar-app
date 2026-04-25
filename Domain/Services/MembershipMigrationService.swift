import Foundation
import SwiftData

@MainActor
final class MembershipMigrationService {
    private let defaults: UserDefaults

    private enum Keys {
        static let didRunLegacyPurchaseCompensation = "membership_migration.did_run_legacy_purchase_compensation"
    }

    init(defaults: UserDefaults = .standard) {
        self.defaults = defaults
    }

    func migrateIfNeeded(
        modelContext: ModelContext,
        preferencesStore: AppPreferencesStore,
        now: Date
    ) throws -> Bool {
        guard defaults.bool(forKey: Keys.didRunLegacyPurchaseCompensation) == false else {
            return false
        }

        defer {
            defaults.set(true, forKey: Keys.didRunLegacyPurchaseCompensation)
        }

        if preferencesStore.membershipEntitlement.isActive {
            return false
        }

        let books = try modelContext.fetch(FetchDescriptor<CalendarBook>())
        let hadLegacyPurchase = books.contains {
            $0.slug != DefaultBookSeed.freeBookSlug && ($0.isPurchased || $0.isUnlocked)
        }

        guard hadLegacyPurchase else {
            return false
        }

        preferencesStore.updateMembershipEntitlement(
            MembershipEntitlement(
                hasAccess: true,
                source: .legacyCompensation,
                startAt: now,
                expireAt: nil,
                lastVerifiedAt: now
            )
        )
        preferencesStore.recordEvent(name: "membership_legacy_migration_success", detail: "legacy_purchase_compensation")
        return true
    }
}

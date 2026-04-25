import Foundation
import StoreKit

@MainActor
final class MembershipStore: ObservableObject {
    struct EntitlementRecord: Equatable {
        let productID: String
        let purchaseDate: Date
        let expirationDate: Date?
    }

    @Published private(set) var productsByPlan: [MembershipPlan: Product] = [:]
    @Published private(set) var isLoading = false
    @Published private(set) var lastErrorMessage: String?

    private let productIDsByPlan: [MembershipPlan: String]
    private let loadProducts: ([String]) async throws -> [Product]
    private let syncPurchases: () async throws -> Void
    private let fetchEntitlementRecords: () async -> [EntitlementRecord]

    init(
        productIDsByPlan: [MembershipPlan: String] = [
            .monthly: "membership_monthly",
            .yearly: "membership_yearly",
        ],
        loadProducts: @escaping ([String]) async throws -> [Product] = { ids in
            try await Product.products(for: ids)
        },
        syncPurchases: @escaping () async throws -> Void = {
            try await AppStore.sync()
        },
        fetchEntitlementRecords: @escaping () async -> [EntitlementRecord] = {
            var records: [EntitlementRecord] = []
            for await result in Transaction.currentEntitlements {
                guard case let .verified(transaction) = result else {
                    continue
                }

                records.append(
                    EntitlementRecord(
                        productID: transaction.productID,
                        purchaseDate: transaction.purchaseDate,
                        expirationDate: transaction.expirationDate
                    )
                )
            }
            return records
        }
    ) {
        self.productIDsByPlan = productIDsByPlan
        self.loadProducts = loadProducts
        self.syncPurchases = syncPurchases
        self.fetchEntitlementRecords = fetchEntitlementRecords
    }

    func prepare() async {
        guard isLoading == false else {
            return
        }

        isLoading = true
        defer { isLoading = false }

        do {
            let products = try await loadProducts(Array(productIDsByPlan.values))
            var resolved: [MembershipPlan: Product] = [:]

            for (plan, productID) in productIDsByPlan {
                if let product = products.first(where: { $0.id == productID }) {
                    resolved[plan] = product
                }
            }

            productsByPlan = resolved
            lastErrorMessage = nil
        } catch {
            lastErrorMessage = "会员商品读取失败，请确认 Scheme 已绑定 StoreKit Configuration。"
        }
    }

    func product(for plan: MembershipPlan) -> Product? {
        productsByPlan[plan]
    }

    func displayPrice(for plan: MembershipPlan, fallback: String) -> String {
        productsByPlan[plan]?.displayPrice ?? fallback
    }

    func purchase(
        plan: MembershipPlan,
        now: Date,
        preferencesStore: AppPreferencesStore
    ) async -> Bool {
        guard let product = productsByPlan[plan] else {
            lastErrorMessage = "未找到会员商品，请先在 Xcode Run Scheme 中启用 StoreKit Configuration。"
            return false
        }

        do {
            let result = try await product.purchase()
            switch result {
            case .success(let verification):
                guard case let .verified(transaction) = verification else {
                    lastErrorMessage = "交易校验失败。"
                    return false
                }

                applyEntitlement(from: transaction, fallbackPlan: plan, now: now, preferencesStore: preferencesStore)
                await transaction.finish()
                lastErrorMessage = nil
                return true
            case .pending:
                lastErrorMessage = "订阅正在等待确认。"
                return false
            case .userCancelled:
                lastErrorMessage = "已取消开通。"
                return false
            @unknown default:
                lastErrorMessage = "订阅未完成。"
                return false
            }
        } catch {
            lastErrorMessage = "开通失败：\(error.localizedDescription)"
            return false
        }
    }

    func restorePurchases(now: Date, preferencesStore: AppPreferencesStore) async -> Bool {
        do {
            try await syncPurchases()
        } catch {
            lastErrorMessage = "恢复购买失败：\(error.localizedDescription)"
            return false
        }

        let records = await fetchEntitlementRecords()
        if let record = records.first, let plan = plan(for: record.productID) {
            applyEntitlement(
                productID: record.productID,
                purchaseDate: record.purchaseDate,
                expirationDate: record.expirationDate,
                fallbackPlan: plan,
                now: now,
                preferencesStore: preferencesStore
            )
            lastErrorMessage = nil
            return true
        }

        lastErrorMessage = "未找到可恢复的会员订阅。"
        return false
    }

    func refreshEntitlement(now: Date, preferencesStore: AppPreferencesStore) async {
        var resolvedEntitlement: MembershipEntitlement?

        for record in await fetchEntitlementRecords() {
            guard let plan = plan(for: record.productID) else {
                continue
            }

            let source: MembershipSource = switch plan {
            case .monthly:
                .subscriptionMonthly
            case .yearly:
                .subscriptionYearly
            }

            resolvedEntitlement = MembershipEntitlement(
                hasAccess: true,
                source: source,
                startAt: record.purchaseDate,
                expireAt: record.expirationDate,
                lastVerifiedAt: now
            )
            break
        }

        if let resolvedEntitlement {
            preferencesStore.updateMembershipEntitlement(resolvedEntitlement)
            lastErrorMessage = nil
        } else if [.subscriptionMonthly, .subscriptionYearly].contains(preferencesStore.membershipEntitlement.source) {
            preferencesStore.updateMembershipEntitlement(.empty)
        }
    }

    private func plan(for productID: String) -> MembershipPlan? {
        productIDsByPlan.first(where: { $0.value == productID })?.key
    }

    private func applyEntitlement(
        from transaction: Transaction,
        fallbackPlan: MembershipPlan,
        now: Date,
        preferencesStore: AppPreferencesStore
    ) {
        applyEntitlement(
            productID: transaction.productID,
            purchaseDate: transaction.purchaseDate,
            expirationDate: transaction.expirationDate,
            fallbackPlan: fallbackPlan,
            now: now,
            preferencesStore: preferencesStore
        )
    }

    private func applyEntitlement(
        productID: String,
        purchaseDate: Date,
        expirationDate: Date?,
        fallbackPlan: MembershipPlan,
        now: Date,
        preferencesStore: AppPreferencesStore
    ) {
        let source: MembershipSource = switch plan(for: productID) ?? fallbackPlan {
        case .monthly:
            .subscriptionMonthly
        case .yearly:
            .subscriptionYearly
        }

        preferencesStore.updateMembershipEntitlement(
            MembershipEntitlement(
                hasAccess: true,
                source: source,
                startAt: purchaseDate,
                expireAt: expirationDate,
                lastVerifiedAt: now
            )
        )
    }
}

import Foundation
import StoreKit

@MainActor
final class MembershipStore: ObservableObject {
    @Published private(set) var productsByPlan: [MembershipPlan: Product] = [:]
    @Published private(set) var isLoading = false
    @Published private(set) var lastErrorMessage: String?

    private let productIDsByPlan: [MembershipPlan: String]

    init(
        productIDsByPlan: [MembershipPlan: String] = [
            .monthly: "com.guozhaoqi.tearoffcalendar.book.summer",
            .yearly: "com.guozhaoqi.tearoffcalendar.book.comic",
        ]
    ) {
        self.productIDsByPlan = productIDsByPlan
    }

    func prepare() async {
        guard isLoading == false else {
            return
        }

        isLoading = true
        defer { isLoading = false }

        do {
            let products = try await Product.products(for: Array(productIDsByPlan.values))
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
            try await AppStore.sync()
        } catch {
            lastErrorMessage = "恢复购买失败：\(error.localizedDescription)"
            return false
        }

        for await result in Transaction.currentEntitlements {
            guard case let .verified(transaction) = result else {
                continue
            }

            if let plan = plan(for: transaction.productID) {
                applyEntitlement(from: transaction, fallbackPlan: plan, now: now, preferencesStore: preferencesStore)
                lastErrorMessage = nil
                return true
            }
        }

        lastErrorMessage = "未找到可恢复的会员订阅。"
        return false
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
        let source: MembershipSource = switch plan(for: transaction.productID) ?? fallbackPlan {
        case .monthly:
            .subscriptionMonthly
        case .yearly:
            .subscriptionYearly
        }

        preferencesStore.updateMembershipEntitlement(
            MembershipEntitlement(
                hasAccess: true,
                source: source,
                startAt: transaction.purchaseDate,
                expireAt: transaction.expirationDate,
                lastVerifiedAt: now
            )
        )
    }
}

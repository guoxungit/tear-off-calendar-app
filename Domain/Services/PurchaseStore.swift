import Foundation
import StoreKit
import SwiftData

@MainActor
final class PurchaseStore: ObservableObject {
    @Published private(set) var productsByID: [String: Product] = [:]
    @Published private(set) var isLoading = false
    @Published private(set) var lastErrorMessage: String?

    private let productIDs: Set<String>

    init(productIDs: Set<String> = Set(DefaultBookSeed.defaults.compactMap(\.productID))) {
        self.productIDs = productIDs
    }

    func prepare() async {
        guard isLoading == false else {
            return
        }

        isLoading = true
        defer { isLoading = false }

        do {
            let products = try await Product.products(for: Array(productIDs))
            productsByID = Dictionary(uniqueKeysWithValues: products.map { ($0.id, $0) })
            lastErrorMessage = nil
        } catch {
            lastErrorMessage = "商品信息读取失败，请确认 Scheme 已绑定 StoreKit Configuration。"
        }
    }

    func purchase(book: CalendarBook, modelContext: ModelContext) async -> Bool {
        guard let productID = DefaultBookSeed.seed(for: book.slug)?.productID else {
            lastErrorMessage = "当前日历本不支持购买。"
            return false
        }

        guard let product = productsByID[productID] else {
            lastErrorMessage = "未找到商品信息，请先在 Xcode Run Scheme 中启用 StoreKit Configuration。"
            return false
        }

        do {
            let result = try await product.purchase()
            switch result {
            case .success(let verification):
                guard case .verified(let transaction) = verification else {
                    lastErrorMessage = "交易校验失败。"
                    return false
                }

                book.isPurchased = true
                book.isUnlocked = true
                try modelContext.save()
                await transaction.finish()
                lastErrorMessage = nil
                return true
            case .pending:
                lastErrorMessage = "购买正在等待确认。"
                return false
            case .userCancelled:
                lastErrorMessage = "已取消购买。"
                return false
            @unknown default:
                lastErrorMessage = "购买未完成。"
                return false
            }
        } catch {
            lastErrorMessage = "购买失败：\(error.localizedDescription)"
            return false
        }
    }

    func restorePurchases(books: [CalendarBook], modelContext: ModelContext) async -> Int {
        do {
            try await AppStore.sync()
        } catch {
            lastErrorMessage = "恢复购买失败：\(error.localizedDescription)"
            return 0
        }

        var restoredCount = 0
        var purchasedProductIDs: Set<String> = []

        for await result in Transaction.currentEntitlements {
            guard case .verified(let transaction) = result else {
                continue
            }

            purchasedProductIDs.insert(transaction.productID)
        }

        for book in books {
            guard let productID = DefaultBookSeed.seed(for: book.slug)?.productID else {
                continue
            }

            if purchasedProductIDs.contains(productID), book.isPurchased == false {
                book.isPurchased = true
                book.isUnlocked = true
                restoredCount += 1
            }
        }

        do {
            try modelContext.save()
            lastErrorMessage = nil
        } catch {
            lastErrorMessage = "恢复状态保存失败：\(error.localizedDescription)"
        }

        return restoredCount
    }
}

import SwiftData
import SwiftUI

struct BooksRootView: View {
    @Environment(\.modelContext) private var modelContext
    @EnvironmentObject private var dependencies: AppDependencies
    @EnvironmentObject private var purchaseStore: PurchaseStore
    @EnvironmentObject private var preferencesStore: AppPreferencesStore

    @Query(sort: \CalendarBook.sortOrder) private var books: [CalendarBook]
    @Query private var states: [UserCalendarState]

    @State private var feedbackMessage: String?
    @State private var errorMessage: String?
    @State private var isProcessing = false

    private var state: UserCalendarState? {
        states.first
    }

    private var currentBook: CalendarBook? {
        dependencies.bookLibraryService.currentBook(state: state, books: books)
    }

    private var freeBooks: [CalendarBook] {
        books.filter { $0.kind == .free }
    }

    private var premiumBooks: [CalendarBook] {
        books.filter { $0.kind == .premium }
    }

    private var rewardBook: CalendarBook? {
        books.first(where: { $0.slug == DefaultBookSeed.rewardBookSlug })
    }

    private var rewardStatus: BookRewardStatus {
        dependencies.bookLibraryService.rewardStatus(state: state, rewardBook: rewardBook)
    }

    var body: some View {
        AppScaffold {
            header

            if let feedbackMessage {
                feedbackBanner(feedbackMessage, color: AppTheme.Colors.primary)
            } else if let errorMessage {
                feedbackBanner(errorMessage, color: AppTheme.Colors.danger)
            } else if let storeError = purchaseStore.lastErrorMessage {
                feedbackBanner(storeError, color: AppTheme.Colors.danger)
            }

            if let currentBook {
                sectionLabel("当前使用中")
                currentBookRow(currentBook, emphasized: true)
            }

            sectionLabel("基础日历本")
            VStack(spacing: 12) {
                ForEach(freeBooks) { book in
                    selectableBookRow(book)
                }
            }

            sectionLabel("主题日历本")
            VStack(spacing: 12) {
                ForEach(premiumBooks) { book in
                    premiumBookRow(book)
                }
            }

            sectionLabel("活动兑换")
            rewardCard
        }
        .task {
            await purchaseStore.prepare()
        }
    }

    private var header: some View {
        HStack(alignment: .center) {
            Text("日历本")
                .font(AppTheme.Typography.pageTitle)
                .foregroundStyle(AppTheme.Colors.textPrimary)

            Spacer(minLength: 12)

            Button("恢复购买") {
                Task {
                    await restorePurchases()
                }
            }
            .font(AppTheme.Typography.sectionTitle)
            .foregroundStyle(AppTheme.Colors.textSecondary)
            .buttonStyle(.plain)
        }
    }

    private func currentBookRow(_ book: CalendarBook, emphasized: Bool) -> some View {
        bookRow(
            book: book,
            subtitle: book.subtitle,
            trailing: AnyView(AppBadge("使用中", tone: .brand)),
            action: {}
        )
        .overlay(
            RoundedRectangle(cornerRadius: AppTheme.Metrics.cardRadius, style: .continuous)
                .stroke(emphasized ? AppTheme.Colors.borderSoft : .clear, lineWidth: 1)
        )
    }

    private func selectableBookRow(_ book: CalendarBook) -> some View {
        let isCurrent = book.slug == currentBook?.slug

        return bookRow(
            book: book,
            subtitle: book.subtitle,
            trailing: AnyView(AppBadge(isCurrent ? "使用中" : "免费", tone: isCurrent ? .brand : .muted)),
            action: {
                guard let state else { return }

                do {
                    try dependencies.bookLibraryService.selectBook(book, state: state, now: dependencies.dateProvider.now())
                    try modelContext.save()
                    feedbackMessage = "已切换到「\(book.title)」"
                    errorMessage = nil
                } catch {
                    errorMessage = error.localizedDescription
                    feedbackMessage = nil
                }
            }
        )
    }

    private func premiumBookRow(_ book: CalendarBook) -> some View {
        let isOwned = book.isUnlocked

        return bookRow(
            book: book,
            subtitle: book.subtitle,
            trailing: AnyView(
                Text(isOwned ? "已拥有" : (DefaultBookSeed.seed(for: book.slug)?.priceLabel ?? "待配置"))
                    .font(.system(size: 13, weight: .medium))
                    .foregroundStyle(AppTheme.Colors.textSecondary)
            ),
            action: {
                if isOwned {
                    guard let state else { return }

                    do {
                        try dependencies.bookLibraryService.selectBook(book, state: state, now: dependencies.dateProvider.now())
                        try modelContext.save()
                        feedbackMessage = "已切换到「\(book.title)」"
                        errorMessage = nil
                    } catch {
                        errorMessage = error.localizedDescription
                        feedbackMessage = nil
                    }
                } else {
                    Task {
                        await purchase(book)
                    }
                }
            }
        )
    }

    private func bookRow(
        book: CalendarBook,
        subtitle: String,
        trailing: AnyView,
        action: @escaping () -> Void
    ) -> some View {
        Button(action: action) {
            HStack(spacing: 14) {
                coverView(for: book)

                VStack(alignment: .leading, spacing: 2) {
                    Text(book.title)
                        .font(.system(size: 15, weight: .semibold))
                        .foregroundStyle(AppTheme.Colors.textPrimary)
                        .frame(maxWidth: .infinity, alignment: .leading)

                    Text(subtitle)
                        .font(.system(size: 12, weight: .regular))
                        .foregroundStyle(AppTheme.Colors.textTertiary)
                        .frame(maxWidth: .infinity, alignment: .leading)
                        .lineLimit(2)
                }

                trailing
            }
            .padding(14)
            .frame(maxWidth: .infinity, minHeight: 72, alignment: .leading)
            .background(AppTheme.Colors.surface, in: RoundedRectangle(cornerRadius: AppTheme.Metrics.cardRadius, style: .continuous))
            .overlay(
                RoundedRectangle(cornerRadius: AppTheme.Metrics.cardRadius, style: .continuous)
                    .stroke(AppTheme.Colors.borderSoft, lineWidth: 1)
            )
            .shadow(color: AppTheme.Colors.shadow.opacity(0.55), radius: 24, x: 0, y: 10)
        }
        .buttonStyle(.plain)
        .disabled(isProcessing)
    }

    private func coverView(for book: CalendarBook) -> some View {
        let accent = Color(appHex: book.accentHex) ?? AppTheme.Colors.primary

        return RoundedRectangle(cornerRadius: AppTheme.Metrics.iconRadius, style: .continuous)
            .fill(
                LinearGradient(
                    colors: [
                        AppTheme.Colors.surfaceSoft,
                        accent.opacity(0.24)
                    ],
                    startPoint: .topLeading,
                    endPoint: .bottomTrailing
                )
            )
            .frame(width: 44, height: 44)
            .overlay(alignment: .topTrailing) {
                TornCorner(size: 16, color: AppTheme.Colors.surface)
            }
            .overlay {
                Text(String(book.title.prefix(1)))
                    .font(.system(size: 15, weight: .semibold))
                    .foregroundStyle(AppTheme.Colors.textSecondary)
            }
    }

    private var rewardCard: some View {
        VStack(alignment: .leading, spacing: 14) {
            Text("累计完成 \(rewardStatus.progress) / \(rewardStatus.total) 页，达到后可兑换限定活动本。")
                .font(.system(size: 13, weight: .medium))
                .foregroundStyle(AppTheme.Colors.textSecondary)

            GeometryReader { proxy in
                ZStack(alignment: .leading) {
                    Capsule(style: .continuous)
                        .fill(AppTheme.Colors.surfaceMuted)

                    Capsule(style: .continuous)
                        .fill(AppTheme.Colors.primary)
                        .frame(width: proxy.size.width * CGFloat(Double(rewardStatus.progress) / Double(max(1, rewardStatus.total))))
                }
            }
            .frame(height: 5)

            HStack {
                Text(rewardStatus.isRedeemed ? "已兑换" : rewardStatus.canRedeem ? "可以兑换" : "还差 \(rewardStatus.remaining) 页")
                    .font(.system(size: 13, weight: .medium))
                    .foregroundStyle(AppTheme.Colors.textSecondary)

                Spacer()

                Button {
                    guard let rewardBook else { return }
                    redeemRewardBook(rewardBook)
                } label: {
                    Text(rewardStatus.isRedeemed ? "已领取" : "去兑换")
                        .font(.system(size: 13, weight: .medium))
                        .foregroundStyle(AppTheme.Colors.primary)
                        .padding(.horizontal, 14)
                        .frame(height: 32)
                        .background(AppTheme.Colors.primarySoft, in: Capsule())
                }
                .buttonStyle(.plain)
                .disabled(rewardStatus.canRedeem == false || rewardStatus.isRedeemed)
            }
        }
        .padding(18)
        .background(AppTheme.Colors.surface, in: RoundedRectangle(cornerRadius: AppTheme.Metrics.cardRadius, style: .continuous))
        .overlay(
            RoundedRectangle(cornerRadius: AppTheme.Metrics.cardRadius, style: .continuous)
                .stroke(AppTheme.Colors.borderSoft, lineWidth: 1)
        )
        .shadow(color: AppTheme.Colors.shadow.opacity(0.55), radius: 24, x: 0, y: 10)
    }

    private func sectionLabel(_ title: String) -> some View {
        Text(title)
            .font(AppTheme.Typography.sectionTitle)
            .foregroundStyle(AppTheme.Colors.textTertiary)
    }

    private func feedbackBanner(_ text: String, color: Color) -> some View {
        Text(text)
            .font(AppTheme.Typography.caption)
            .foregroundStyle(color)
            .padding(.horizontal, 14)
            .padding(.vertical, 12)
            .frame(maxWidth: .infinity, alignment: .leading)
            .background(AppTheme.Colors.surface, in: RoundedRectangle(cornerRadius: 18, style: .continuous))
            .overlay(
                RoundedRectangle(cornerRadius: 18, style: .continuous)
                    .stroke(AppTheme.Colors.borderSoft, lineWidth: 1)
            )
    }

    private func redeemRewardBook(_ book: CalendarBook) {
        guard let state else { return }

        do {
            try dependencies.bookLibraryService.redeemRewardBook(
                rewardBook: book,
                state: state,
                now: dependencies.dateProvider.now()
            )
            try modelContext.save()
            feedbackMessage = "已兑换「\(book.title)」，现在可以切换使用。"
            errorMessage = nil
            preferencesStore.recordEvent(name: "reward_book_redeemed", detail: book.slug)
        } catch {
            errorMessage = error.localizedDescription
            feedbackMessage = nil
        }
    }

    private func purchase(_ book: CalendarBook) async {
        isProcessing = true
        defer { isProcessing = false }

        let purchased = await purchaseStore.purchase(book: book, modelContext: modelContext)
        if purchased {
            feedbackMessage = "购买成功，已解锁「\(book.title)」。"
            errorMessage = nil
            preferencesStore.recordEvent(name: "premium_book_purchased", detail: book.slug)
        } else if let storeError = purchaseStore.lastErrorMessage {
            errorMessage = storeError
            feedbackMessage = nil
        }
    }

    private func restorePurchases() async {
        isProcessing = true
        defer { isProcessing = false }

        let restored = await purchaseStore.restorePurchases(books: books, modelContext: modelContext)
        if restored > 0 {
            feedbackMessage = "已恢复 \(restored) 个已购主题。"
            errorMessage = nil
        } else if let storeError = purchaseStore.lastErrorMessage {
            errorMessage = storeError
            feedbackMessage = nil
        } else {
            feedbackMessage = "没有可恢复的购买记录。"
            errorMessage = nil
        }
    }
}

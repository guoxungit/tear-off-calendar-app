import SwiftData
import SwiftUI

private enum BooksSegment: String, CaseIterable {
    case library = "我的日历本"
    case store = "商店"
}

struct BooksRootView: View {
    @Environment(\.modelContext) private var modelContext
    @EnvironmentObject private var dependencies: AppDependencies
    @EnvironmentObject private var purchaseStore: PurchaseStore
    @EnvironmentObject private var preferencesStore: AppPreferencesStore

    @Query(sort: \CalendarBook.sortOrder) private var books: [CalendarBook]
    @Query private var states: [UserCalendarState]

    @State private var selectedSegment: BooksSegment = .library
    @State private var feedbackMessage: String?
    @State private var errorMessage: String?
    @State private var isProcessing = false

    private var state: UserCalendarState? {
        states.first
    }

    private var currentBook: CalendarBook? {
        dependencies.bookLibraryService.currentBook(state: state, books: books)
    }

    private var unlockedBooks: [CalendarBook] {
        books.filter(\.isUnlocked)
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
            HStack {
                Text("日历本")
                    .font(AppTheme.Typography.display(28, weight: .semibold))
                    .foregroundStyle(AppTheme.Colors.ink)

                Spacer()

                Button("恢复购买") {
                    Task {
                        await restorePurchases()
                    }
                }
                .font(.caption.weight(.semibold))
                .foregroundStyle(AppTheme.Colors.primary)
            }

            segmentedControl

            if let currentBook {
                currentBookCard(currentBook)
            }

            if let feedbackMessage {
                stateBanner(feedbackMessage, isWarning: false, systemImage: "checkmark.seal.fill")
            } else if let errorMessage {
                stateBanner(errorMessage, isWarning: true, systemImage: "exclamationmark.triangle.fill")
            } else if let storeError = purchaseStore.lastErrorMessage {
                stateBanner(storeError, isWarning: true, systemImage: "cart.badge.exclamationmark")
            }

            switch selectedSegment {
            case .library:
                librarySection
            case .store:
                storeSection
            }

            rewardSection
        }
        .task {
            await purchaseStore.prepare()
        }
    }

    private var segmentedControl: some View {
        HStack(spacing: 0) {
            ForEach(BooksSegment.allCases, id: \.self) { segment in
                Button {
                    selectedSegment = segment
                } label: {
                    Text(segment.rawValue)
                        .font(.subheadline.weight(.semibold))
                        .foregroundStyle(selectedSegment == segment ? AppTheme.Colors.card : AppTheme.Colors.secondaryText)
                        .frame(maxWidth: .infinity)
                        .frame(height: 38)
                        .background(
                            Capsule(style: .continuous)
                                .fill(selectedSegment == segment ? AppTheme.Colors.ink : .clear)
                        )
                }
                .buttonStyle(.plain)
            }
        }
        .padding(4)
        .background(AppTheme.Colors.surfaceTint.opacity(0.46), in: Capsule())
        .overlay(
            Capsule()
                .stroke(AppTheme.Colors.outline.opacity(0.75), lineWidth: 1)
        )
    }

    private func currentBookCard(_ book: CalendarBook) -> some View {
        let theme = BookVisualTheme.make(for: book)

        return AppSurfaceCard(background: AppTheme.Colors.card, padding: 18) {
            HStack(spacing: 16) {
                coverView(for: book, size: CGSize(width: 104, height: 138))

                VStack(alignment: .leading, spacing: 10) {
                    HStack {
                        Text("当前使用")
                            .font(.caption.weight(.semibold))
                            .foregroundStyle(AppTheme.Colors.secondaryText)

                        Spacer()

                        AppBadge(book.kindDisplayName, tone: theme.badgeTone)
                    }

                    Text(book.title)
                        .font(AppTheme.Typography.display(24, weight: .semibold))
                        .foregroundStyle(theme.ink)

                    Text(book.subtitle)
                        .font(.subheadline)
                        .foregroundStyle(AppTheme.Colors.secondaryText)

                    HStack(spacing: 12) {
                        statPill("累计 \(state?.completedPageCount ?? 0) 页")
                        statPill(book.isPurchased ? "已解锁" : "免费使用中")
                    }
                }
            }
        }
    }

    private var librarySection: some View {
        VStack(alignment: .leading, spacing: 12) {
            sectionHeader("我的日历本", subtitle: "只显示已经解锁的主题，点击即可切换到今天页生效。")

            ForEach(unlockedBooks) { book in
                libraryBookCard(book)
            }
        }
    }

    private var storeSection: some View {
        VStack(alignment: .leading, spacing: 12) {
            sectionHeader("付费主题", subtitle: "付费本和活动本完全分轨，活动本不通过购买获得。")

            ForEach(premiumBooks) { book in
                premiumBookCard(book)
            }
        }
    }

    private var rewardSection: some View {
        VStack(alignment: .leading, spacing: 12) {
            sectionHeader("活动奖励本", subtitle: "累计完成页数达到 90 页后可直接兑换。")

            if let rewardBook {
                AppSurfaceCard(background: AppTheme.Colors.card, padding: 18) {
                    VStack(alignment: .leading, spacing: 16) {
                        HStack(spacing: 16) {
                            coverView(for: rewardBook, size: CGSize(width: 92, height: 120))

                            VStack(alignment: .leading, spacing: 8) {
                                HStack {
                                    Text(rewardBook.title)
                                        .font(AppTheme.Typography.ui(22, weight: .semibold))
                                        .foregroundStyle(AppTheme.Colors.ink)
                                    Spacer()
                                    AppBadge("活动本", tone: .info, icon: "gift")
                                }

                                Text("已完成 \(state?.completedPageCount ?? 0) 页，当前兑换进度 \(rewardStatus.progress)/\(rewardStatus.total)。")
                                    .font(.subheadline)
                                    .foregroundStyle(AppTheme.Colors.secondaryText)

                                Text(rewardStatus.isRedeemed ? "已兑换，可在「我的日历本」中切换使用。" : "未兑换前不会出现在可切换列表。")
                                    .font(.footnote)
                                    .foregroundStyle(AppTheme.Colors.secondaryText)
                            }
                        }

                        ProgressView(value: Double(rewardStatus.progress), total: Double(rewardStatus.total))
                            .tint(BookVisualTheme.make(for: rewardBook).accent)

                        HStack {
                            Text(rewardStatus.isRedeemed ? "已兑换" : rewardStatus.canRedeem ? "可以兑换" : "还差 \(rewardStatus.remaining) 页")
                                .font(.subheadline.weight(.semibold))
                                .foregroundStyle(AppTheme.Colors.ink)

                            Spacer()

                            Button {
                                redeemRewardBook(rewardBook)
                            } label: {
                                Text(rewardStatus.isRedeemed ? "已领取" : "兑换活动本")
                                    .font(.subheadline.weight(.semibold))
                                    .foregroundStyle(rewardStatus.canRedeem ? AppTheme.Colors.card : AppTheme.Colors.secondaryText)
                                    .padding(.horizontal, 16)
                                    .padding(.vertical, 10)
                                    .background(
                                        RoundedRectangle(cornerRadius: 14, style: .continuous)
                                            .fill(rewardStatus.canRedeem ? AppTheme.Colors.ink : AppTheme.Colors.paper)
                                    )
                            }
                            .buttonStyle(.plain)
                            .disabled(rewardStatus.canRedeem == false || rewardStatus.isRedeemed)
                        }
                    }
                }
            }
        }
    }

    private func libraryBookCard(_ book: CalendarBook) -> some View {
        let isCurrent = book.slug == currentBook?.slug
        let theme = BookVisualTheme.make(for: book)

        return Button {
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
        } label: {
            AppSurfaceCard(background: AppTheme.Colors.card, padding: 18) {
                HStack(spacing: 16) {
                    coverView(for: book, size: CGSize(width: 86, height: 112))

                    VStack(alignment: .leading, spacing: 8) {
                        HStack {
                            Text(book.title)
                                .font(AppTheme.Typography.ui(21, weight: .semibold))
                                .foregroundStyle(theme.ink)
                            Spacer()
                            AppBadge(isCurrent ? "使用中" : "已解锁", tone: isCurrent ? theme.badgeTone : .success)
                        }

                        Text(book.subtitle)
                            .font(.subheadline)
                            .foregroundStyle(AppTheme.Colors.secondaryText)

                        Text(isCurrent ? "今天页已应用这套样式。" : "点击切换后，今天页会立即同步样式。")
                            .font(.footnote)
                            .foregroundStyle(AppTheme.Colors.secondaryText)
                    }
                }
            }
        }
        .buttonStyle(.plain)
    }

    private func premiumBookCard(_ book: CalendarBook) -> some View {
        let isOwned = book.isUnlocked

        return AppSurfaceCard(background: AppTheme.Colors.card, padding: 18) {
            HStack(spacing: 16) {
                coverView(for: book, size: CGSize(width: 86, height: 112))

                VStack(alignment: .leading, spacing: 8) {
                    HStack {
                        Text(book.title)
                            .font(AppTheme.Typography.ui(21, weight: .semibold))
                            .foregroundStyle(AppTheme.Colors.ink)
                        Spacer()
                        AppBadge(isOwned ? "已拥有" : "付费本", tone: isOwned ? .success : .warning)
                    }

                    Text(book.subtitle)
                        .font(.subheadline)
                        .foregroundStyle(AppTheme.Colors.secondaryText)

                    Text(DefaultBookSeed.seed(for: book.slug)?.priceLabel ?? "待配置")
                        .font(.subheadline.weight(.semibold))
                        .foregroundStyle(AppTheme.Colors.ink)

                    HStack(spacing: 10) {
                        Button {
                            if isOwned {
                                selectedSegment = .library
                            } else {
                                Task {
                                    await purchase(book)
                                }
                            }
                        } label: {
                            Text(isOwned ? "去切换" : "立即购买")
                                .font(.subheadline.weight(.semibold))
                                .foregroundStyle(AppTheme.Colors.card)
                                .padding(.horizontal, 16)
                                .padding(.vertical, 10)
                                .background(AppTheme.Colors.ink, in: RoundedRectangle(cornerRadius: 14, style: .continuous))
                        }
                        .buttonStyle(.plain)
                        .disabled(isProcessing)

                        Text(isOwned ? "购买后可重复进入和使用。" : "使用 StoreKit Configuration 可本地验证购买流程。")
                            .font(.footnote)
                            .foregroundStyle(AppTheme.Colors.secondaryText)
                    }
                }
            }
        }
    }

    private func coverView(for book: CalendarBook, size: CGSize) -> some View {
        let theme = BookVisualTheme.make(for: book)

        return RoundedRectangle(cornerRadius: 18, style: .continuous)
            .fill(theme.headerGradient)
            .frame(width: size.width, height: size.height)
            .overlay(alignment: .topTrailing) {
                Image(systemName: theme.ornament)
                    .font(.system(size: 18, weight: .semibold))
                    .foregroundStyle(theme.secondaryAccent.opacity(0.9))
                    .padding(12)
            }
            .overlay(alignment: .bottomLeading) {
                VStack(alignment: .leading, spacing: 5) {
                    Text(book.title)
                        .font(AppTheme.Typography.display(16, weight: .bold))
                        .foregroundStyle(theme.ink)
                        .lineLimit(2)

                    Text(book.kindDisplayName)
                        .font(.caption.weight(.semibold))
                        .foregroundStyle(AppTheme.Colors.secondaryText)
                }
                .padding(12)
            }
            .overlay(
                RoundedRectangle(cornerRadius: 18, style: .continuous)
                    .stroke(AppTheme.Colors.outline.opacity(0.7), lineWidth: 1)
            )
            .shadow(color: AppTheme.Colors.shadow.opacity(0.25), radius: 14, x: 0, y: 10)
    }

    private func sectionHeader(_ title: String, subtitle: String) -> some View {
        VStack(alignment: .leading, spacing: 4) {
            Text(title)
                .font(AppTheme.Typography.ui(19, weight: .semibold))
                .foregroundStyle(AppTheme.Colors.ink)

            Text(subtitle)
                .font(.footnote)
                .foregroundStyle(AppTheme.Colors.secondaryText)
        }
    }

    private func stateBanner(_ text: String, isWarning: Bool, systemImage: String) -> some View {
        HStack(spacing: 10) {
            Image(systemName: systemImage)
                .font(.system(size: 15, weight: .semibold))
            Text(text)
                .font(.subheadline.weight(.semibold))
            Spacer()
        }
        .foregroundStyle(AppTheme.Colors.ink)
        .padding(14)
        .background(AppTheme.Colors.card, in: RoundedRectangle(cornerRadius: 14, style: .continuous))
        .overlay(alignment: .leading) {
            Rectangle()
                .fill(isWarning ? AppTheme.Colors.warning : AppTheme.Colors.success)
                .frame(width: 4)
                .clipShape(RoundedRectangle(cornerRadius: 4, style: .continuous))
        }
    }

    private func statPill(_ title: String) -> some View {
        Text(title)
            .font(.caption.weight(.semibold))
            .foregroundStyle(AppTheme.Colors.secondaryText)
            .padding(.horizontal, 10)
            .padding(.vertical, 7)
            .background(AppTheme.Colors.paper, in: Capsule())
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

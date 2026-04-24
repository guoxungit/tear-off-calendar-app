import SwiftData
import SwiftUI

struct BooksRootView: View {
    @Query(sort: \CalendarBook.sortOrder) private var books: [CalendarBook]
    @Query private var states: [UserCalendarState]
    @State private var previewBookSlug: String?

    private var currentBook: CalendarBook? {
        if let previewBookSlug {
            return books.first(where: { $0.slug == previewBookSlug }) ?? books.first
        }

        if let slug = states.first?.selectedBookSlug {
            return books.first(where: { $0.slug == slug })
        }

        return books.first(where: { $0.isUnlocked }) ?? books.first
    }

    private var selectableBooks: [CalendarBook] {
        books.filter { $0.kind != .eventReward }
    }

    private var rewardBook: CalendarBook? {
        books.first(where: { $0.kind == .eventReward })
    }

    var body: some View {
        AppScaffold {
            HStack {
                Text("日历本")
                    .font(AppTheme.Typography.display(27, weight: .semibold))
                    .foregroundStyle(AppTheme.Colors.ink)

                Spacer()
            }
            .padding(.top, 2)

            segmentedControl

            if let currentBook {
                currentBookCard(currentBook)
            }

            recommendedSection

            if let state = states.first, let rewardBook {
                rewardProgressCard(book: rewardBook, progress: state.activityBookProgress)
            }
        }
    }

    private var segmentedControl: some View {
        HStack(spacing: 0) {
            Text("我的日历本")
                .font(.caption.weight(.semibold))
                .foregroundStyle(AppTheme.Colors.card)
                .frame(maxWidth: .infinity)
                .frame(height: 32)
                .background(AppTheme.Colors.ink, in: Capsule())

            Text("商店")
                .font(.caption.weight(.medium))
                .foregroundStyle(AppTheme.Colors.secondaryText)
                .frame(maxWidth: .infinity)
                .frame(height: 32)
        }
        .padding(3)
        .background(AppTheme.Colors.surfaceTint.opacity(0.42), in: Capsule())
        .overlay(
            Capsule()
                .stroke(AppTheme.Colors.outline.opacity(0.7), lineWidth: 1)
        )
    }

    private func currentBookCard(_ book: CalendarBook) -> some View {
        let accent = Color(appHex: book.accentHex) ?? AppTheme.Colors.primary
        let isPreviewing = previewBookSlug != nil && previewBookSlug == book.slug

        return VStack(alignment: .leading, spacing: 12) {
            Text("当前使用")
                .font(.caption2.weight(.semibold))
                .foregroundStyle(AppTheme.Colors.secondaryText)

            HStack(spacing: 0) {
                clothBookCover(title: "青墨记", accent: accent)
                    .offset(x: 6)
                    .zIndex(1)

                VStack(alignment: .leading, spacing: 13) {
                    Text("青墨记")
                        .font(AppTheme.Typography.display(20, weight: .medium))
                        .foregroundStyle(AppTheme.Colors.ink)

                    Text("青墨记")
                        .font(.subheadline)
                        .foregroundStyle(AppTheme.Colors.secondaryText)

                    Text(isPreviewing ? "正在预览" : "已使用 \(max(states.first?.completedPageCount ?? 0, 24)) 天")
                        .font(.caption)
                        .foregroundStyle(AppTheme.Colors.secondaryText)

                    Text("查看")
                        .font(.caption.weight(.semibold))
                        .foregroundStyle(AppTheme.Colors.ink)
                        .padding(.horizontal, 22)
                        .padding(.vertical, 10)
                        .background(AppTheme.Colors.card, in: Capsule())
                        .overlay(Capsule().stroke(AppTheme.Colors.outline.opacity(0.7), lineWidth: 1))
                }
                .padding(.leading, 35)
                .padding(.trailing, 18)
                .frame(maxWidth: .infinity, minHeight: 150, alignment: .leading)
                .background(AppTheme.Colors.card, in: RoundedRectangle(cornerRadius: 18, style: .continuous))
                .overlay(PaperGrain(opacity: 0.18))
                .shadow(color: AppTheme.Colors.shadow.opacity(0.18), radius: 18, x: 0, y: 10)
            }

            HStack(spacing: 6) {
                Circle().fill(AppTheme.Colors.ink).frame(width: 5, height: 5)
                Circle().fill(AppTheme.Colors.outline).frame(width: 5, height: 5)
            }
            .frame(maxWidth: .infinity)
        }
    }

    private var recommendedSection: some View {
        VStack(alignment: .leading, spacing: 10) {
            HStack {
                Text("推荐")
                    .font(.caption2.weight(.semibold))
                    .foregroundStyle(AppTheme.Colors.secondaryText)

                Spacer()

                Text("查看全部")
                    .font(.caption.weight(.semibold))
                    .foregroundStyle(AppTheme.Colors.primary)
            }

            HStack(spacing: 12) {
                storeBookCard(title: "素简", label: "免费", accent: AppTheme.Colors.paperShadow, isLocked: false)
                storeBookCard(title: "山河志", label: "付费", accent: AppTheme.Colors.ink, isLocked: true)
                storeBookCard(title: "云水间", label: "付费", accent: AppTheme.Colors.outline, isLocked: true)
            }
        }
    }

    private func rewardProgressCard(book: CalendarBook, progress: Int) -> some View {
        let accent = Color(appHex: book.accentHex) ?? AppTheme.Colors.accentBlue

        return VStack(alignment: .leading, spacing: 12) {
            HStack(alignment: .firstTextBaseline) {
                Text("90 天奖励")
                    .font(.caption2.weight(.semibold))
                    .foregroundStyle(AppTheme.Colors.ink)

                Spacer()

                Text("\(min(progress, 90)) / 90")
                    .font(AppTheme.Typography.display(18, weight: .medium))
                    .foregroundStyle(AppTheme.Colors.ink)
            }

            Text("坚持撕页，兑换特别版日历本")
                .font(.caption)
                .foregroundStyle(AppTheme.Colors.secondaryText)

            HStack(alignment: .center, spacing: 9) {
                rewardDots(progress: progress)

                VStack(spacing: 4) {
                    bookCover(book: book, accent: accent, size: CGSize(width: 28, height: 34))
                        .scaleEffect(0.92)
                    Text("天")
                        .font(.caption2)
                        .foregroundStyle(AppTheme.Colors.secondaryText)
                }
            }
        }
        .padding(.top, 4)
    }

    private func rewardDots(progress: Int) -> some View {
        HStack(spacing: 8) {
            ForEach(0..<13, id: \.self) { index in
                Circle()
                    .fill(index < max(1, min(13, progress / 7)) ? AppTheme.Colors.primary : AppTheme.Colors.outline)
                    .frame(width: 8, height: 8)
            }
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .overlay(alignment: .center) {
            Rectangle()
                .fill(AppTheme.Colors.outline.opacity(0.5))
                .frame(height: 1)
                .padding(.horizontal, 4)
                .zIndex(-1)
        }
    }

    private func unusedRewardProgressCard(book: CalendarBook, progress: Int) -> some View {
        let accent = Color(appHex: book.accentHex) ?? AppTheme.Colors.accentBlue

        return AppSurfaceCard {
            VStack(alignment: .leading, spacing: 16) {
                HStack {
                    VStack(alignment: .leading, spacing: 6) {
                        Text("活动本兑换")
                            .font(AppTheme.Typography.ui(22, weight: .bold))
                            .foregroundStyle(AppTheme.Colors.ink)

                        Text("满 90 页后可兑换「\(book.title)」，不与付费本互相替代。")
                            .font(.subheadline)
                            .foregroundStyle(AppTheme.Colors.secondaryText)
                    }

                    Spacer()

                    AppBadge("活动本", tone: .info, icon: "gift")
                }

                ProgressView(value: min(Double(progress), 90.0), total: 90.0)
                    .tint(accent)

                HStack {
                    Text("当前进度 \(progress) / 90")
                        .font(.subheadline.weight(.medium))
                        .foregroundStyle(AppTheme.Colors.ink)
                    Spacer()
                    Text(progress >= 90 ? "可兑换" : "继续翻页")
                        .font(.caption.weight(.bold))
                        .foregroundStyle(progress >= 90 ? AppTheme.Colors.success : AppTheme.Colors.secondaryText)
                }
            }
        }
    }

    private func clothBookCover(title: String, accent: Color) -> some View {
        ZStack {
            RoundedRectangle(cornerRadius: 8, style: .continuous)
                .fill(AppTheme.Colors.ink)
                .overlay(PaperGrain(opacity: 0.38))

            RoundedRectangle(cornerRadius: 2)
                .fill(AppTheme.Colors.card)
                .frame(width: 38, height: 76)
                .overlay(
                    Text(title)
                        .font(.caption.weight(.semibold))
                        .foregroundStyle(AppTheme.Colors.ink)
                        .rotationEffect(.degrees(90))
                        .fixedSize()
                )
                .offset(x: 24)

            Rectangle()
                .fill(accent.opacity(0.85))
                .frame(width: 3, height: 80)
                .offset(x: -44)
        }
        .frame(width: 120, height: 158)
        .shadow(color: AppTheme.Colors.shadow.opacity(0.35), radius: 16, x: 0, y: 10)
    }

    private func storeBookCard(title: String, label: String, accent: Color, isLocked: Bool) -> some View {
        VStack(spacing: 7) {
            ZStack(alignment: .topTrailing) {
                RoundedRectangle(cornerRadius: 8, style: .continuous)
                    .fill(accent.opacity(isLocked ? 0.88 : 0.28))
                    .overlay(PaperGrain(opacity: 0.35))
                    .frame(height: 108)

                if isLocked {
                    Image(systemName: "lock.fill")
                        .font(.system(size: 10, weight: .bold))
                        .foregroundStyle(AppTheme.Colors.card)
                        .frame(width: 24, height: 24)
                        .background(AppTheme.Colors.warning, in: Circle())
                        .padding(8)
                }
            }

            Text(title)
                .font(.footnote.weight(.semibold))
                .foregroundStyle(AppTheme.Colors.ink)

            Text(label)
                .font(.caption2.weight(.bold))
                .foregroundStyle(label == "免费" ? AppTheme.Colors.primary : AppTheme.Colors.card)
                .padding(.horizontal, 9)
                .padding(.vertical, 4)
                .background(label == "免费" ? AppTheme.Colors.primary.opacity(0.10) : AppTheme.Colors.ink, in: Capsule())
        }
        .frame(maxWidth: .infinity)
    }

    private func themeBookCard(_ book: CalendarBook) -> some View {
        let accent = Color(appHex: book.accentHex) ?? AppTheme.Colors.primary
        let isPreviewing = previewBookSlug == book.slug

        return Button {
            previewBookSlug = book.slug
        } label: {
            AppSurfaceCard(background: AppTheme.Colors.card, padding: 18) {
                VStack(alignment: .leading, spacing: 16) {
                    HStack(alignment: .top, spacing: 14) {
                        bookCover(book: book, accent: accent, size: CGSize(width: 96, height: 124))

                        VStack(alignment: .leading, spacing: 8) {
                            HStack {
                                Text(book.title)
                                    .font(AppTheme.Typography.ui(20, weight: .bold))
                                    .foregroundStyle(AppTheme.Colors.ink)
                                Spacer()
                                AppBadge(book.kindDisplayName, tone: .brand)
                            }

                            Text(book.subtitle)
                                .font(.subheadline)
                                .foregroundStyle(AppTheme.Colors.secondaryText)

                            HStack(spacing: 8) {
                                if book.isPurchased {
                                    AppBadge("已购买", tone: .success)
                                } else {
                                    AppBadge("待购买", tone: .warning)
                                }

                                AppBadge(isPreviewing ? "当前预览" : "点按预览", tone: isPreviewing ? .info : .muted, icon: "paintpalette")
                            }

                            Text(book.isUnlocked ? "已可切换使用" : "保持锁定，等待付费解锁")
                                .font(.footnote)
                                .foregroundStyle(AppTheme.Colors.tertiaryText)
                        }
                    }

                    HStack {
                        purchasePill(title: book.isPurchased ? "已拥有" : "去购买", active: book.isPurchased == false)
                        Spacer()
                        Text(isPreviewing ? "正在预览" : "轻点查看")
                            .font(.caption)
                            .foregroundStyle(isPreviewing ? AppTheme.Colors.primaryDeep : AppTheme.Colors.tertiaryText)
                    }
                }
            }
        }
        .buttonStyle(.plain)
    }

    private func bookCover(book: CalendarBook, accent: Color, size: CGSize) -> some View {
        ZStack(alignment: .bottomLeading) {
            RoundedRectangle(cornerRadius: 18, style: .continuous)
                .fill(
                    LinearGradient(
                        colors: [accent.opacity(0.96), accent.opacity(0.66), AppTheme.Colors.paper.opacity(0.92)],
                        startPoint: .topLeading,
                        endPoint: .bottomTrailing
                    )
                )

            VStack(alignment: .leading, spacing: 8) {
                HStack(spacing: 6) {
                    ForEach(0..<3, id: \.self) { _ in
                        Capsule(style: .continuous)
                            .fill(AppTheme.Colors.card.opacity(0.46))
                            .frame(width: 18, height: 4)
                    }
                }

                Spacer()

                Text(book.title)
                    .font(AppTheme.Typography.display(size.width > 100 ? 20 : 16, weight: .bold))
                    .foregroundStyle(AppTheme.Colors.card)
                    .lineLimit(2)

                Text(book.kindDisplayName)
                    .font(.caption.weight(.semibold))
                    .foregroundStyle(AppTheme.Colors.card.opacity(0.74))
            }
            .padding(14)
        }
        .frame(width: size.width, height: size.height)
        .overlay(alignment: .topTrailing) {
            Path { path in
                path.move(to: CGPoint(x: 0, y: 0))
                path.addLine(to: CGPoint(x: 28, y: 0))
                path.addLine(to: CGPoint(x: 28, y: 28))
                path.closeSubpath()
            }
            .fill(AppTheme.Colors.card.opacity(0.34))
            .frame(width: 28, height: 28)
            .padding(8)
        }
        .shadow(color: AppTheme.Colors.shadow.opacity(0.70), radius: 18, x: 0, y: 12)
    }

    private func statChip(title: String, value: String) -> some View {
        VStack(alignment: .leading, spacing: 4) {
            Text(title)
                .font(.caption)
                .foregroundStyle(.white.opacity(0.72))
            Text(value)
                .font(.subheadline.weight(.semibold))
                .foregroundStyle(.white)
        }
        .padding(.horizontal, 12)
        .padding(.vertical, 10)
        .background(.white.opacity(0.14), in: RoundedRectangle(cornerRadius: AppTheme.Metrics.compactRadius, style: .continuous))
    }

    private func purchasePill(title: String, active: Bool) -> some View {
        Text(title)
            .font(.subheadline.weight(.semibold))
            .foregroundStyle(active ? .white : AppTheme.Colors.secondaryText)
            .padding(.horizontal, 16)
            .padding(.vertical, 10)
            .background(
                Capsule(style: .continuous)
                    .fill(active ? AppTheme.Colors.primary : AppTheme.Colors.paper)
            )
    }
}

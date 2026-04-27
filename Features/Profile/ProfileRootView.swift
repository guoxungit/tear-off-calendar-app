import SwiftData
import SwiftUI

struct ProfileRootView: View {
    @EnvironmentObject private var dependencies: AppDependencies
    @EnvironmentObject private var router: AppRouter
    @EnvironmentObject private var preferencesStore: AppPreferencesStore

    @Query(sort: \Anniversary.targetDate) private var anniversaries: [Anniversary]
    @Query private var states: [UserCalendarState]
    @Query(sort: \TearPageRecord.tornAt, order: .reverse) private var tearRecords: [TearPageRecord]
    @Query(sort: \CalendarBook.sortOrder) private var books: [CalendarBook]

    private let calendar = Calendar.appGregorian

    private var state: UserCalendarState? {
        states.first
    }

    private var currentDate: Date {
        calendar.startOfDay(for: dependencies.dateProvider.now())
    }

    private var membershipSnapshot: MembershipAccessSnapshot {
        preferencesStore.currentMembershipSnapshot(
            now: currentDate,
            accessService: dependencies.membershipAccessService
        )
    }

    private var currentBook: CalendarBook? {
        guard let slug = state?.selectedBookSlug else {
            return books.first
        }

        return books.first(where: { $0.slug == slug }) ?? books.first
    }

    private var featuredAnniversary: FeaturedAnniversary? {
        dependencies.featuredAnniversaryService.selectFeaturedAnniversary(
            from: anniversaries,
            on: currentDate
        )
    }

    private var streakCount: Int {
        let dayKeys = Set(tearRecords.map(\.dayKey))
        var cursor = state?.lastTearOffDate.map { calendar.startOfDay(for: $0) } ?? currentDate
        var count = 0

        while true {
            let key = CalendarDay.dayKey(for: cursor, calendar: calendar)
            guard dayKeys.contains(key) else {
                break
            }

            count += 1

            guard let previous = calendar.date(byAdding: .day, value: -1, to: cursor) else {
                break
            }
            cursor = previous
        }

        return count
    }

    var body: some View {
        AppScaffold {
            header
            overviewCard
            themePreviewCard
            anniversariesCard
        }
    }

    private var header: some View {
        HStack(alignment: .center) {
            Text("我的")
                .font(AppTheme.Typography.pageTitle)
                .foregroundStyle(AppTheme.Colors.textPrimary)

            Spacer(minLength: 12)

            Button {
                router.showSettingsCenter()
            } label: {
                Image(systemName: "gearshape")
                    .font(.system(size: 18, weight: .medium))
                    .foregroundStyle(AppTheme.Colors.textSecondary)
                    .frame(width: 32, height: 32)
            }
            .buttonStyle(.plain)
        }
    }

    private var overviewCard: some View {
        VStack(alignment: .leading, spacing: 18) {
            HStack(alignment: .top, spacing: 14) {
                VStack(alignment: .leading, spacing: 6) {
                    Text("这本日历，已经被你亲手留下 \(state?.completedPageCount ?? 0) 页。")
                        .font(.system(size: 22, weight: .semibold))
                        .foregroundStyle(AppTheme.Colors.textPrimary)
                        .fixedSize(horizontal: false, vertical: true)

                    Text(profileLeadCopy)
                        .font(AppTheme.Typography.body)
                        .foregroundStyle(AppTheme.Colors.textSecondary)
                }

                Spacer(minLength: 12)

                AppBadge(membershipStatusBadge, tone: membershipSnapshot.entitlement.isActive ? .success : .brand)
            }

            HStack(spacing: 12) {
                statusMetricCard(title: "累计撕页", value: "\(state?.completedPageCount ?? 0)", suffix: "页")
                statusMetricCard(title: "连续记录", value: "\(streakCount)", suffix: "天")
                statusMetricCard(title: membershipMetricTitle, value: membershipMetricValue, suffix: membershipMetricSuffix)
            }

            Button {
                router.showMembershipPaywall(source: "profile_membership_card")
            } label: {
                HStack(spacing: 12) {
                    Circle()
                        .fill(AppTheme.Colors.primarySoft)
                        .frame(width: 40, height: 40)
                        .overlay {
                            Image(systemName: membershipSnapshot.entitlement.isActive ? "sparkles" : "hourglass")
                                .font(.system(size: 16, weight: .semibold))
                                .foregroundStyle(AppTheme.Colors.primary)
                        }

                    VStack(alignment: .leading, spacing: 4) {
                        Text(membershipCardTitle)
                            .font(.system(size: 15, weight: .semibold))
                            .foregroundStyle(AppTheme.Colors.textPrimary)

                        Text(membershipCardSubtitle)
                            .font(AppTheme.Typography.caption)
                            .foregroundStyle(AppTheme.Colors.textTertiary)
                            .fixedSize(horizontal: false, vertical: true)
                    }

                    Spacer()

                    Image(systemName: "chevron.right")
                        .font(.system(size: 12, weight: .semibold))
                        .foregroundStyle(AppTheme.Colors.textTertiary)
                }
                .padding(.horizontal, 16)
                .padding(.vertical, 14)
                .background(AppTheme.Colors.surfaceSoft, in: RoundedRectangle(cornerRadius: 20, style: .continuous))
            }
            .buttonStyle(.plain)
        }
        .padding(22)
        .background(AppTheme.Colors.surface, in: RoundedRectangle(cornerRadius: AppTheme.Metrics.mainCardRadius, style: .continuous))
        .overlay(
            RoundedRectangle(cornerRadius: AppTheme.Metrics.mainCardRadius, style: .continuous)
                .stroke(AppTheme.Colors.borderSoft, lineWidth: 1)
        )
        .shadow(color: AppTheme.Colors.shadow.opacity(0.85), radius: 32, x: 0, y: 12)
    }

    private func statusMetricCard(title: String, value: String, suffix: String) -> some View {
        VStack(alignment: .leading, spacing: 10) {
            HStack(alignment: .firstTextBaseline, spacing: 2) {
                Text(value)
                    .font(.system(size: 22, weight: .bold))
                    .foregroundStyle(AppTheme.Colors.textPrimary)

                Text(suffix)
                    .font(.system(size: 12, weight: .medium))
                    .foregroundStyle(AppTheme.Colors.textTertiary)
            }

            Text(title)
                .font(AppTheme.Typography.label)
                .foregroundStyle(AppTheme.Colors.textTertiary)
        }
        .padding(14)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(AppTheme.Colors.surfaceSoft, in: RoundedRectangle(cornerRadius: 20, style: .continuous))
    }

    private var themePreviewCard: some View {
        Button {
            router.showThemeCenter()
        } label: {
            VStack(alignment: .leading, spacing: 16) {
                HStack(alignment: .top) {
                    VStack(alignment: .leading, spacing: 4) {
                        Text("外观主题")
                            .font(.system(size: 17, weight: .semibold))
                            .foregroundStyle(AppTheme.Colors.textPrimary)

                        Text("现在正在用 \(currentBook?.title ?? "初始化主题")，也可以顺手看看下一本日历想长什么样。")
                            .font(AppTheme.Typography.caption)
                            .foregroundStyle(AppTheme.Colors.textSecondary)
                            .fixedSize(horizontal: false, vertical: true)
                    }

                    Spacer(minLength: 12)

                    Text(membershipSnapshot.entitlement.isActive ? "全部可切换" : "会员可解锁更多")
                        .font(AppTheme.Typography.label)
                        .foregroundStyle(membershipSnapshot.entitlement.isActive ? AppTheme.Colors.primary : AppTheme.Colors.textTertiary)
                }

                HStack(spacing: 12) {
                    ForEach(Array(themePreviewBooks.enumerated()), id: \.element.id) { index, book in
                        themePreviewTile(
                            book,
                            isCurrent: book.slug == currentBook?.slug,
                            isDimmed: membershipSnapshot.entitlement.isActive == false && index > 0
                        )
                    }
                }

                HStack(spacing: 8) {
                    Text(themeCardFooter)
                        .font(AppTheme.Typography.caption)
                        .foregroundStyle(AppTheme.Colors.textTertiary)

                    Spacer()

                    Image(systemName: "chevron.right")
                        .font(.system(size: 12, weight: .semibold))
                        .foregroundStyle(AppTheme.Colors.textTertiary)
                }
            }
            .padding(20)
            .background(AppTheme.Colors.surface, in: RoundedRectangle(cornerRadius: AppTheme.Metrics.cardRadius, style: .continuous))
            .overlay(
                RoundedRectangle(cornerRadius: AppTheme.Metrics.cardRadius, style: .continuous)
                    .stroke(AppTheme.Colors.borderSoft, lineWidth: 1)
            )
            .shadow(color: AppTheme.Colors.shadow.opacity(0.55), radius: 24, x: 0, y: 10)
        }
        .buttonStyle(.plain)
    }

    private func themePreviewTile(_ book: CalendarBook, isCurrent: Bool, isDimmed: Bool) -> some View {
        let accent = Color(appHex: book.accentHex) ?? AppTheme.Colors.primary

        return VStack(alignment: .leading, spacing: 8) {
            ZStack(alignment: .topTrailing) {
                RoundedRectangle(cornerRadius: 20, style: .continuous)
                    .fill(
                        LinearGradient(
                            colors: [accent.opacity(0.18), .white],
                            startPoint: .topTrailing,
                            endPoint: .bottomLeading
                        )
                    )
                    .overlay(
                        RoundedRectangle(cornerRadius: 20, style: .continuous)
                            .stroke(isCurrent ? accent.opacity(0.45) : AppTheme.Colors.borderSoft, lineWidth: 1)
                    )

                TornCorner(size: 24, color: accent.opacity(0.16))
                    .padding(1)

                VStack(alignment: .leading, spacing: 6) {
                    Text("25")
                        .font(.system(size: 28, weight: .bold))
                        .foregroundStyle(AppTheme.Colors.textPrimary)

                    HStack(spacing: 6) {
                        ForEach(0..<3, id: \.self) { _ in
                            Circle()
                                .fill(accent.opacity(0.28))
                                .frame(width: 6, height: 6)
                        }
                    }

                    RoundedRectangle(cornerRadius: 2, style: .continuous)
                        .fill(accent.opacity(0.92))
                        .frame(width: 18, height: 4)
                }
                .padding(12)
                .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .topLeading)
            }
            .frame(height: 102)

            HStack(spacing: 6) {
                Text(book.title)
                    .font(.system(size: 12, weight: .semibold))
                    .foregroundStyle(AppTheme.Colors.textPrimary)
                    .lineLimit(1)

                if isCurrent {
                    Image(systemName: "checkmark.circle.fill")
                        .font(.system(size: 11, weight: .semibold))
                        .foregroundStyle(AppTheme.Colors.primary)
                } else if isDimmed {
                    Image(systemName: "lock.fill")
                        .font(.system(size: 10, weight: .semibold))
                        .foregroundStyle(AppTheme.Colors.textTertiary)
                }
            }
        }
        .opacity(isDimmed ? 0.72 : 1)
        .frame(maxWidth: .infinity, alignment: .leading)
    }

    private var anniversariesCard: some View {
        VStack(alignment: .leading, spacing: 12) {
            HStack {
                Text("纪念日提醒")
                    .font(AppTheme.Typography.sectionTitle)
                    .foregroundStyle(AppTheme.Colors.textTertiary)

                Spacer()

                Button {
                    openAnniversaryCenter()
                } label: {
                    Text(anniversaries.isEmpty ? "去添加" : "管理")
                        .font(AppTheme.Typography.label)
                        .foregroundStyle(AppTheme.Colors.textSecondary)
                }
                .buttonStyle(.plain)
            }

            if let featuredAnniversary {
                Button {
                    openAnniversaryCenter()
                } label: {
                    VStack(alignment: .leading, spacing: 14) {
                        HStack(alignment: .top) {
                            VStack(alignment: .leading, spacing: 4) {
                                Text(featuredAnniversary.headline)
                                    .font(.system(size: 13, weight: .medium))
                                    .foregroundStyle(AppTheme.Colors.primary)

                                Text(featuredAnniversary.title)
                                    .font(.system(size: 20, weight: .semibold))
                                    .foregroundStyle(AppTheme.Colors.textPrimary)
                            }

                            Spacer(minLength: 12)

                            AppBadge(featuredAnniversary.isPinned ? "置顶提醒" : "最近一个", tone: featuredAnniversary.isPinned ? .brand : .info)
                        }

                        Text(featuredAnniversary.dateText)
                            .font(AppTheme.Typography.body)
                            .foregroundStyle(AppTheme.Colors.textSecondary)

                        HStack(spacing: 8) {
                            Text(featuredAnniversary.supporting)
                                .font(AppTheme.Typography.caption)
                                .foregroundStyle(AppTheme.Colors.textTertiary)

                            Spacer()

                            Text(anniversaryFooter)
                                .font(AppTheme.Typography.label)
                                .foregroundStyle(AppTheme.Colors.textTertiary)
                        }
                    }
                    .padding(20)
                    .background(AppTheme.Colors.surface, in: RoundedRectangle(cornerRadius: AppTheme.Metrics.cardRadius, style: .continuous))
                    .overlay(
                        RoundedRectangle(cornerRadius: AppTheme.Metrics.cardRadius, style: .continuous)
                            .stroke(AppTheme.Colors.borderSoft, lineWidth: 1)
                    )
                    .shadow(color: AppTheme.Colors.shadow.opacity(0.55), radius: 24, x: 0, y: 10)
                }
                .buttonStyle(.plain)
            } else {
                Button {
                    openAnniversaryCenter()
                } label: {
                    VStack(alignment: .leading, spacing: 8) {
                        Text("还没有替未来留一个值得等待的日子。")
                            .font(.system(size: 16, weight: .semibold))
                            .foregroundStyle(AppTheme.Colors.textPrimary)

                        Text("写下生日、纪念日或出发日，到那天之前，这里会一直替你记着。")
                            .font(AppTheme.Typography.caption)
                            .foregroundStyle(AppTheme.Colors.textSecondary)
                            .fixedSize(horizontal: false, vertical: true)

                        Text("添加第一个纪念日")
                            .font(AppTheme.Typography.label)
                            .foregroundStyle(AppTheme.Colors.primary)
                            .padding(.top, 4)
                    }
                    .padding(20)
                    .frame(maxWidth: .infinity, alignment: .leading)
                    .background(AppTheme.Colors.surface, in: RoundedRectangle(cornerRadius: AppTheme.Metrics.cardRadius, style: .continuous))
                    .overlay(
                        RoundedRectangle(cornerRadius: AppTheme.Metrics.cardRadius, style: .continuous)
                            .stroke(AppTheme.Colors.borderSoft, lineWidth: 1)
                    )
                    .shadow(color: AppTheme.Colors.shadow.opacity(0.55), radius: 24, x: 0, y: 10)
                }
                .buttonStyle(.plain)
            }
        }
    }

    private var membershipStatusBadge: String {
        membershipSnapshot.entitlement.isActive ? "会员进行中" : (membershipSnapshot.isTrialActive ? "试用进行中" : "试用结束")
    }

    private var membershipMetricTitle: String {
        membershipSnapshot.entitlement.isActive ? "会员状态" : "试用剩余"
    }

    private var membershipMetricValue: String {
        if membershipSnapshot.entitlement.isActive {
            return "已开通"
        }

        return "\(membershipSnapshot.remainingTrialDays)"
    }

    private var membershipMetricSuffix: String {
        membershipSnapshot.entitlement.isActive ? "会员" : "天"
    }

    private var profileLeadCopy: String {
        if membershipSnapshot.entitlement.isActive {
            return "连续 \(streakCount) 天把今天亲手留了下来，完整撕页、农历节气和主题外观都在手边。"
        }

        if membershipSnapshot.isTrialActive {
            return "你还在 \(membershipSnapshot.remainingTrialDays) 天免费体验里，先把这一阵子的日子，慢慢撕出手感。"
        }

        return "免费体验已经结束，想继续补撕、看完整农历和换更多主题，可以随时回来开通会员。"
    }

    private var membershipCardTitle: String {
        if membershipSnapshot.entitlement.isActive {
            if let expireAt = membershipSnapshot.entitlement.expireAt {
                return "会员有效期至 \(AppDateFormatting.yearMonthDay.string(from: expireAt))"
            }

            return "会员已解锁"
        }

        if membershipSnapshot.isTrialActive {
            return "免费体验还剩 \(membershipSnapshot.remainingTrialDays) 天"
        }

        return "继续把日子完整地留下来"
    }

    private var membershipCardSubtitle: String {
        if membershipSnapshot.entitlement.isActive {
            if membershipSnapshot.entitlement.source == .redeemCode {
                return "兑换码已经替你解锁了完整功能。"
            }

            return "补撕、完整农历节气和全部主题外观都已经打开。"
        }

        if membershipSnapshot.isTrialActive {
            return "现在已经能体验基础撕页和日历浏览，会员会继续把补撕、纪念日和主题也带回来。"
        }

        return "开通后可以继续补撕、保留完整农历节气，也能换更多风格的日历本。"
    }

    private var themePreviewBooks: [CalendarBook] {
        var candidates: [CalendarBook] = []

        if let currentBook {
            candidates.append(currentBook)
        }

        for book in books where candidates.contains(where: { $0.id == book.id }) == false {
            candidates.append(book)
        }

        return Array(candidates.prefix(3))
    }

    private var themeCardFooter: String {
        if membershipSnapshot.entitlement.isActive {
            return "已经解锁全部主题，挑一本顺手的继续用。"
        }

        return "先看看每一本的样子，喜欢的主题再解锁。"
    }

    private var anniversaryFooter: String {
        anniversaries.count > 1 ? "共 \(anniversaries.count) 个纪念日" : "只有这一个也很重要"
    }

    private func openAnniversaryCenter() {
        if dependencies.membershipAccessService.canUseAnniversary(snapshot: membershipSnapshot) {
            router.showAnniversaryCenter()
        } else {
            preferencesStore.recordEvent(name: "feature_locked_trigger", detail: "anniversary")
            router.showMembershipPaywall(source: "profile_anniversary_locked")
        }
    }
}

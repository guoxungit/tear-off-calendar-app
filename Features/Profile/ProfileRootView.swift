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
            userCard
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

            Button {
                router.showRedeemCode(source: "profile_membership_card")
            } label: {
                HStack {
                    VStack(alignment: .leading, spacing: 4) {
                        Text("兑换码入口")
                            .font(.system(size: 15, weight: .semibold))
                            .foregroundStyle(AppTheme.Colors.textPrimary)

                        Text("有福利码时可直接兑换会员权益。")
                            .font(AppTheme.Typography.caption)
                            .foregroundStyle(AppTheme.Colors.textTertiary)
                    }

                    Spacer()

                    Text("去兑换")
                        .font(AppTheme.Typography.label)
                        .foregroundStyle(AppTheme.Colors.primary)
                }
                .padding(.horizontal, 16)
                .frame(height: 52)
                .background(AppTheme.Colors.surfaceSoft, in: RoundedRectangle(cornerRadius: 18, style: .continuous))
            }
            .buttonStyle(.plain)

            Button {
                if membershipSnapshot.entitlement.isActive {
                    router.showThemeCenter()
                } else {
                    preferencesStore.recordEvent(name: "feature_locked_trigger", detail: "appearance_theme")
                    router.showMembershipPaywall(source: "profile_theme_locked")
                }
            } label: {
                HStack {
                    VStack(alignment: .leading, spacing: 4) {
                        Text("外观主题")
                            .font(.system(size: 15, weight: .semibold))
                            .foregroundStyle(AppTheme.Colors.textPrimary)

                        Text(themeCardSubtitle)
                            .font(AppTheme.Typography.caption)
                            .foregroundStyle(AppTheme.Colors.textTertiary)
                    }

                    Spacer()

                    Image(systemName: "chevron.right")
                        .font(.system(size: 12, weight: .semibold))
                        .foregroundStyle(AppTheme.Colors.textTertiary)
                }
                .padding(.horizontal, 16)
                .frame(height: 52)
                .background(AppTheme.Colors.surfaceSoft, in: RoundedRectangle(cornerRadius: 18, style: .continuous))
            }
            .buttonStyle(.plain)
        }
    }

    private var userCard: some View {
        VStack(alignment: .leading, spacing: 18) {
            HStack(spacing: 14) {
                ProfileLeafAvatar()
                    .frame(width: 48, height: 48)

                VStack(alignment: .leading, spacing: 2) {
                    Text("小确幸")
                        .font(.system(size: 18, weight: .semibold))
                        .foregroundStyle(AppTheme.Colors.textPrimary)

                    Text("每一天都值得撕掉的记念")
                        .font(.system(size: 13, weight: .regular))
                        .foregroundStyle(AppTheme.Colors.textTertiary)
                }
            }

                HStack(spacing: 0) {
                    metricBlock(title: "累计撕页", value: "\(state?.completedPageCount ?? 0)", suffix: "天")
                    metricDivider
                    metricBlock(title: "连续撕页", value: "\(streakCount)", suffix: "天")
                    metricDivider
                    metricBlock(
                        title: membershipSnapshot.entitlement.isActive ? "会员状态" : "试用剩余",
                        value: membershipStatusValue,
                        suffix: membershipStatusSuffix
                    )
            }
            .padding(14)
            .background(AppTheme.Colors.surfaceSoft, in: RoundedRectangle(cornerRadius: 18, style: .continuous))

            Button {
                router.showMembershipPaywall(source: "profile_membership_card")
            } label: {
                HStack {
                    VStack(alignment: .leading, spacing: 4) {
                        Text(membershipCardTitle)
                            .font(.system(size: 15, weight: .semibold))
                            .foregroundStyle(AppTheme.Colors.textPrimary)

                        Text(membershipCardSubtitle)
                            .font(AppTheme.Typography.caption)
                            .foregroundStyle(AppTheme.Colors.textTertiary)
                    }

                    Spacer()

                    Image(systemName: "chevron.right")
                        .font(.system(size: 12, weight: .semibold))
                        .foregroundStyle(AppTheme.Colors.textTertiary)
                }
                .padding(.horizontal, 16)
                .frame(height: 54)
                .background(AppTheme.Colors.surface, in: RoundedRectangle(cornerRadius: 18, style: .continuous))
                .overlay(
                    RoundedRectangle(cornerRadius: 18, style: .continuous)
                        .stroke(AppTheme.Colors.borderSoft, lineWidth: 1)
                )
            }
            .buttonStyle(.plain)
        }
        .padding(20)
        .background(AppTheme.Colors.surface, in: RoundedRectangle(cornerRadius: AppTheme.Metrics.mainCardRadius, style: .continuous))
        .overlay(
            RoundedRectangle(cornerRadius: AppTheme.Metrics.mainCardRadius, style: .continuous)
                .stroke(AppTheme.Colors.borderSoft, lineWidth: 1)
        )
        .shadow(color: AppTheme.Colors.shadow.opacity(0.85), radius: 32, x: 0, y: 12)
    }

    private func metricBlock(title: String, value: String, suffix: String) -> some View {
        VStack(spacing: 4) {
            HStack(alignment: .firstTextBaseline, spacing: 2) {
                Text(value)
                    .font(.system(size: 22, weight: .bold))
                    .foregroundStyle(AppTheme.Colors.textPrimary)

                Text(suffix)
                    .font(.system(size: 12, weight: .regular))
                    .foregroundStyle(AppTheme.Colors.textTertiary)
            }

            Text(title)
                .font(.system(size: 12, weight: .regular))
                .foregroundStyle(AppTheme.Colors.textTertiary)
        }
        .frame(maxWidth: .infinity)
    }

    private var metricDivider: some View {
        Rectangle()
            .fill(AppTheme.Colors.divider)
            .frame(width: 1)
            .padding(.vertical, 6)
    }

    private var anniversariesCard: some View {
        VStack(alignment: .leading, spacing: 12) {
            HStack {
                Text("纪念日")
                    .font(AppTheme.Typography.sectionTitle)
                    .foregroundStyle(AppTheme.Colors.textTertiary)

                Spacer()

                Button {
                    openAnniversaryCenter()
                } label: {
                    Text("全部")
                        .font(AppTheme.Typography.label)
                        .foregroundStyle(AppTheme.Colors.textSecondary)
                }
                .buttonStyle(.plain)
            }

            if anniversaries.isEmpty {
                VStack(alignment: .leading, spacing: 6) {
                    Text("还没有纪念日")
                        .font(.system(size: 15, weight: .medium))
                        .foregroundStyle(AppTheme.Colors.textPrimary)

                    Text("添加一个重要日期后，这里会显示最近的倒数日。")
                        .font(.system(size: 12, weight: .regular))
                        .foregroundStyle(AppTheme.Colors.textTertiary)
                }
                .padding(.horizontal, 18)
                .frame(maxWidth: .infinity, minHeight: 96, alignment: .leading)
                .background(AppTheme.Colors.surface, in: RoundedRectangle(cornerRadius: AppTheme.Metrics.cardRadius, style: .continuous))
                .overlay(
                    RoundedRectangle(cornerRadius: AppTheme.Metrics.cardRadius, style: .continuous)
                        .stroke(AppTheme.Colors.borderSoft, lineWidth: 1)
                )
                .shadow(color: AppTheme.Colors.shadow.opacity(0.55), radius: 24, x: 0, y: 10)
            } else {
                VStack(spacing: 0) {
                    ForEach(Array(anniversaries.prefix(3).enumerated()), id: \.element.id) { index, anniversary in
                        anniversaryRow(anniversary)

                        if index < min(2, anniversaries.count - 1) {
                            Rectangle()
                                .fill(AppTheme.Colors.divider)
                                .frame(height: 1)
                                .padding(.leading, 72)
                        }
                    }
                }
                .background(AppTheme.Colors.surface, in: RoundedRectangle(cornerRadius: AppTheme.Metrics.cardRadius, style: .continuous))
                .overlay(
                    RoundedRectangle(cornerRadius: AppTheme.Metrics.cardRadius, style: .continuous)
                        .stroke(AppTheme.Colors.borderSoft, lineWidth: 1)
                )
                .shadow(color: AppTheme.Colors.shadow.opacity(0.55), radius: 24, x: 0, y: 10)
            }
        }
    }

    private var membershipStatusValue: String {
        if membershipSnapshot.entitlement.isActive {
            return "已开通"
        }

        return "\(membershipSnapshot.remainingTrialDays)"
    }

    private var membershipStatusSuffix: String {
        if membershipSnapshot.entitlement.isActive {
            return "会员"
        }

        return "天"
    }

    private var membershipCardTitle: String {
        if membershipSnapshot.entitlement.isActive {
            if let expireAt = membershipSnapshot.entitlement.expireAt {
                return "会员有效期至 \(AppDateFormatting.yearMonthDay.string(from: expireAt))"
            }

            return "会员已解锁"
        }

        if membershipSnapshot.isTrialActive {
            return "免费体验剩余 \(membershipSnapshot.remainingTrialDays) 天"
        }

        return "免费体验已结束"
    }

    private var membershipCardSubtitle: String {
        if membershipSnapshot.entitlement.isActive {
            if membershipSnapshot.entitlement.source == .redeemCode {
                return "来源：兑换码，已解锁全部功能。"
            }

            return "已解锁全部功能。"
        }

        if membershipSnapshot.isTrialActive {
            return "开通会员后可继续使用完整撕页体验。"
        }

        return "开通会员后继续使用完整功能。"
    }

    private func anniversaryRow(_ anniversary: Anniversary) -> some View {
        let delta = dayDelta(to: anniversary.targetDate)

        return Button {
            openAnniversaryCenter()
        } label: {
            HStack(spacing: 12) {
                Circle()
                    .fill(AppTheme.Colors.surfaceSoft)
                    .frame(width: 36, height: 36)
                    .overlay {
                        Image(systemName: anniversary.isPinned ? "pin" : "calendar")
                            .font(.system(size: 14, weight: .medium))
                            .foregroundStyle(AppTheme.Colors.textTertiary)
                    }

                VStack(alignment: .leading, spacing: 2) {
                    Text(anniversary.title)
                        .font(.system(size: 15, weight: .medium))
                        .foregroundStyle(AppTheme.Colors.textPrimary)

                    Text(AppDateFormatting.yearMonthDay.string(from: anniversary.targetDate))
                        .font(.system(size: 12, weight: .regular))
                        .foregroundStyle(AppTheme.Colors.textTertiary)
                }

                Spacer()

                HStack(alignment: .firstTextBaseline, spacing: 2) {
                    Text("\(abs(delta))")
                        .font(.system(size: 18, weight: .bold))
                        .foregroundStyle(AppTheme.Colors.primary)

                    Text("天")
                        .font(.system(size: 12, weight: .medium))
                        .foregroundStyle(AppTheme.Colors.primary)
                }
            }
            .padding(.horizontal, 18)
            .frame(height: 64)
        }
        .buttonStyle(.plain)
    }

    private func dayDelta(to targetDate: Date) -> Int {
        calendar.dateComponents(
            [.day],
            from: currentDate,
            to: calendar.startOfDay(for: targetDate)
        ).day ?? 0
    }

    private func openAnniversaryCenter() {
        if dependencies.membershipAccessService.canUseAnniversary(snapshot: membershipSnapshot) {
            router.showAnniversaryCenter()
        } else {
            preferencesStore.recordEvent(name: "feature_locked_trigger", detail: "anniversary")
            router.showMembershipPaywall(source: "profile_anniversary_locked")
        }
    }

    private var themeCardSubtitle: String {
        let currentThemeTitle = state.flatMap { currentState in
            books.first(where: { $0.slug == currentState.selectedBookSlug })?.title
        } ?? "初始化主题"

        if membershipSnapshot.entitlement.isActive {
            return "当前：\(currentThemeTitle)，可切换全部主题。"
        }

        return "当前：\(currentThemeTitle)，开通会员可解锁更多主题。"
    }
}

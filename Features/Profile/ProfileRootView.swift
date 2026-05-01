import SwiftData
import SwiftUI

struct ProfileRootView: View {
    @EnvironmentObject private var dependencies: AppDependencies
    @EnvironmentObject private var router: AppRouter
    @EnvironmentObject private var preferencesStore: AppPreferencesStore

    @Query private var states: [UserCalendarState]
    @Query(sort: \TearPageRecord.tornAt, order: .reverse) private var tearRecords: [TearPageRecord]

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
            membershipCard
            statsCard
            menuCard
            footer
        }
    }

    private var header: some View {
        AppPageHeader(title: "我的") {
            Button {
                router.showSettingsCenter()
            } label: {
                Image(systemName: "gearshape")
                    .font(.system(size: 17, weight: .medium))
                    .foregroundStyle(AppTheme.Colors.textSecondary)
                    .frame(width: 34, height: 34)
                    .background(AppTheme.Colors.surface, in: Circle())
                    .overlay(
                        Circle()
                            .stroke(AppTheme.Colors.borderSoft, lineWidth: 1)
                    )
            }
            .buttonStyle(.plain)
            .accessibilityLabel("设置")
        }
        .padding(.bottom, -14)
    }

    private var membershipCard: some View {
        Button {
            router.showMembershipPaywall(source: "profile_membership_card")
        } label: {
            HStack(spacing: 14) {
                calendarAvatar

                VStack(alignment: .leading, spacing: 5) {
                    Text(membershipTitle)
                        .font(.system(size: 17, weight: .semibold))
                        .foregroundStyle(AppTheme.Colors.textPrimary)

                    Text(membershipSubtitle)
                        .font(AppTheme.Typography.caption)
                        .foregroundStyle(AppTheme.Colors.textTertiary)
                        .lineLimit(1)
                }

                Spacer(minLength: 12)

                Text(membershipActionTitle)
                    .font(.system(size: 13, weight: .semibold))
                    .foregroundStyle(.white)
                    .padding(.horizontal, 14)
                    .frame(height: 34)
                    .background(AppTheme.Colors.primary, in: Capsule())
            }
            .padding(18)
            .background(AppTheme.Colors.surface, in: RoundedRectangle(cornerRadius: AppTheme.Metrics.mainCardRadius, style: .continuous))
            .overlay(
                RoundedRectangle(cornerRadius: AppTheme.Metrics.mainCardRadius, style: .continuous)
                    .stroke(AppTheme.Colors.borderSoft, lineWidth: 1)
            )
            .shadow(color: AppTheme.Colors.shadow.opacity(0.62), radius: 24, x: 0, y: 10)
        }
        .buttonStyle(.plain)
    }

    private var calendarAvatar: some View {
        RoundedRectangle(cornerRadius: 18, style: .continuous)
            .fill(
                LinearGradient(
                    colors: [
                        AppTheme.Colors.surfaceSoft,
                        AppTheme.Colors.primaryLight.opacity(0.36)
                    ],
                    startPoint: .topLeading,
                    endPoint: .bottomTrailing
                )
            )
            .frame(width: 52, height: 52)
            .overlay(alignment: .topTrailing) {
                TornCorner(size: 18, color: AppTheme.Colors.surfaceSoft)
                    .padding(1)
            }
            .overlay {
                VStack(spacing: 2) {
                    Text("31")
                        .font(.system(size: 18, weight: .bold))
                        .foregroundStyle(AppTheme.Colors.textPrimary)

                    HStack(spacing: 3) {
                        ForEach(0..<3, id: \.self) { index in
                            Circle()
                                .fill(index == 2 ? AppTheme.Colors.primary : AppTheme.Colors.textTertiary.opacity(0.3))
                                .frame(width: 4, height: 4)
                        }
                    }
                }
            }
    }

    private var statsCard: some View {
        HStack(spacing: 0) {
            profileMetric(title: "已撕", value: "\(state?.completedPageCount ?? 0)", suffix: "页")
            metricDivider
            profileMetric(title: "连续", value: "\(streakCount)", suffix: "天")
            metricDivider
            profileMetric(title: membershipSnapshot.entitlement.isActive ? "会员" : "体验", value: membershipMetricValue, suffix: membershipMetricSuffix)
        }
        .padding(.vertical, 18)
        .background(AppTheme.Colors.surface, in: RoundedRectangle(cornerRadius: AppTheme.Metrics.cardRadius, style: .continuous))
        .overlay(
            RoundedRectangle(cornerRadius: AppTheme.Metrics.cardRadius, style: .continuous)
                .stroke(AppTheme.Colors.borderSoft, lineWidth: 1)
        )
        .shadow(color: AppTheme.Colors.shadow.opacity(0.38), radius: 18, x: 0, y: 8)
    }

    private func profileMetric(title: String, value: String, suffix: String) -> some View {
        VStack(spacing: 6) {
            HStack(alignment: .firstTextBaseline, spacing: 2) {
                Text(value)
                    .font(.system(size: 24, weight: .bold))
                    .foregroundStyle(AppTheme.Colors.textPrimary)

                Text(suffix)
                    .font(.system(size: 12, weight: .medium))
                    .foregroundStyle(AppTheme.Colors.textTertiary)
            }

            Text(title)
                .font(AppTheme.Typography.label)
                .foregroundStyle(AppTheme.Colors.textTertiary)
        }
        .frame(maxWidth: .infinity)
    }

    private var metricDivider: some View {
        Rectangle()
            .fill(AppTheme.Colors.divider)
            .frame(width: 1, height: 36)
    }

    private var menuCard: some View {
        VStack(spacing: 0) {
            profileMenuButton(icon: "sparkles", title: "会员与订阅") {
                router.showMembershipPaywall(source: "profile_menu")
            }

            rowDivider

            profileMenuButton(icon: "calendar.badge.clock", title: "纪念日") {
                openAnniversaryCenter()
            }

            rowDivider

            profileMenuButton(icon: "bell", title: "提醒设置") {
                openReminderCenter()
            }

            rowDivider

            profileMenuButton(icon: "ticket", title: "兑换码") {
                router.showRedeemCode(source: "profile_menu")
            }

            rowDivider

            profileMenuButton(icon: "gearshape", title: "设置") {
                router.showSettingsCenter()
            }
        }
        .background(AppTheme.Colors.surface, in: RoundedRectangle(cornerRadius: AppTheme.Metrics.cardRadius, style: .continuous))
        .overlay(
            RoundedRectangle(cornerRadius: AppTheme.Metrics.cardRadius, style: .continuous)
                .stroke(AppTheme.Colors.borderSoft, lineWidth: 1)
        )
        .shadow(color: AppTheme.Colors.shadow.opacity(0.34), radius: 18, x: 0, y: 8)
    }

    private func profileMenuButton(icon: String, title: String, action: @escaping () -> Void) -> some View {
        Button(action: action) {
            HStack(spacing: 13) {
                RoundedRectangle(cornerRadius: 14, style: .continuous)
                    .fill(AppTheme.Colors.surfaceSoft)
                    .frame(width: 34, height: 34)
                    .overlay {
                        Image(systemName: icon)
                            .font(.system(size: 15, weight: .medium))
                            .foregroundStyle(AppTheme.Colors.textSecondary)
                    }

                Text(title)
                    .font(.system(size: 15, weight: .medium))
                    .foregroundStyle(AppTheme.Colors.textPrimary)

                Spacer()

                Image(systemName: "chevron.right")
                    .font(.system(size: 12, weight: .semibold))
                    .foregroundStyle(AppTheme.Colors.textTertiary)
            }
            .padding(.horizontal, 18)
            .frame(height: 58)
        }
        .buttonStyle(.plain)
    }

    private var rowDivider: some View {
        Rectangle()
            .fill(AppTheme.Colors.divider)
            .frame(height: 1)
            .padding(.leading, 65)
    }

    private var footer: some View {
        Text("版本 1.0 · 安静地留下每一天")
            .font(AppTheme.Typography.caption)
            .foregroundStyle(AppTheme.Colors.textTertiary)
            .frame(maxWidth: .infinity)
            .padding(.top, 2)
    }

    private var membershipTitle: String {
        membershipSnapshot.entitlement.isActive ? "可撕日历会员" : "免费体验"
    }

    private var membershipSubtitle: String {
        if membershipSnapshot.entitlement.isActive {
            if let expireAt = membershipSnapshot.entitlement.expireAt {
                return "有效期至 \(AppDateFormatting.yearMonthDay.string(from: expireAt))"
            }

            return "完整功能已解锁"
        }

        if membershipSnapshot.isTrialActive {
            return "剩余 \(membershipSnapshot.remainingTrialDays) 天"
        }

        return "体验已结束"
    }

    private var membershipActionTitle: String {
        membershipSnapshot.entitlement.isActive ? "管理" : "升级"
    }

    private var membershipMetricValue: String {
        membershipSnapshot.entitlement.isActive ? "已开通" : "\(membershipSnapshot.remainingTrialDays)"
    }

    private var membershipMetricSuffix: String {
        membershipSnapshot.entitlement.isActive ? "" : "天"
    }

    private func openAnniversaryCenter() {
        if dependencies.membershipAccessService.canUseAnniversary(snapshot: membershipSnapshot) {
            router.showAnniversaryCenter()
        } else {
            preferencesStore.recordEvent(name: "feature_locked_trigger", detail: "anniversary")
            router.showMembershipPaywall(source: "profile_anniversary_locked")
        }
    }

    private func openReminderCenter() {
        if dependencies.membershipAccessService.canUseReminder(snapshot: membershipSnapshot) {
            router.showReminderCenter()
        } else {
            preferencesStore.recordEvent(name: "feature_locked_trigger", detail: "reminder")
            router.showMembershipPaywall(source: "profile_reminder_locked")
        }
    }
}

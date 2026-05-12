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
        calendar.startOfDay(for: dependencies.currentDate)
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
            profileStatusCard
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

    private var profileStatusCard: some View {
        Button {
            router.showMembershipPaywall(source: "profile_membership_card")
        } label: {
            VStack(spacing: 0) {
                HStack(spacing: 16) {
                    membershipAvatar

                    VStack(alignment: .leading, spacing: 7) {
                        Text(membershipTitle)
                            .font(.system(size: 17, weight: .semibold))
                            .foregroundStyle(AppTheme.Colors.textPrimary)
                            .lineLimit(1)
                            .minimumScaleFactor(0.9)

                        Text(membershipSubtitle)
                            .font(AppTheme.Typography.caption)
                            .foregroundStyle(AppTheme.Colors.textTertiary)
                            .lineLimit(1)
                            .minimumScaleFactor(0.82)
                    }

                    Spacer(minLength: 12)

                    Text(membershipActionTitle)
                        .font(.system(size: 13, weight: .semibold))
                        .foregroundStyle(membershipSnapshot.entitlement.isActive ? .white : AppTheme.Colors.textPrimary)
                        .padding(.horizontal, 15)
                        .frame(height: 36)
                        .background(membershipActionBackground, in: Capsule())
                }
                .padding(.horizontal, 28)
                .frame(height: 106)
                .background(
                    LinearGradient(
                        colors: [
                            Color(red: 1.0, green: 0.98, blue: 0.93),
                            Color(red: 0.96, green: 0.90, blue: 0.81).opacity(0.74),
                            AppTheme.Colors.surface.opacity(0.88)
                        ],
                        startPoint: .leading,
                        endPoint: .trailing
                    )
                )

                HStack(spacing: 0) {
                    profileMetric(title: "已撕", value: "\(state?.completedPageCount ?? 0)", suffix: "页")
                    metricDivider
                    profileMetric(title: "连续", value: "\(streakCount)", suffix: "天")
                    metricDivider
                    membershipStat
                }
                .frame(height: 94)
                .background(AppTheme.Colors.surface.opacity(0.92))
            }
            .clipShape(RoundedRectangle(cornerRadius: 26, style: .continuous))
            .overlay(
                RoundedRectangle(cornerRadius: 26, style: .continuous)
                    .stroke(Color(red: 0.88, green: 0.79, blue: 0.66).opacity(0.26), lineWidth: 1)
            )
            .shadow(color: AppTheme.Colors.shadow.opacity(0.48), radius: 24, x: 0, y: 12)
        }
        .buttonStyle(.plain)
    }

    private var membershipActionBackground: some ShapeStyle {
        if membershipSnapshot.entitlement.isActive {
            return AnyShapeStyle(
                LinearGradient(
                    colors: [
                        Color(red: 0.16, green: 0.15, blue: 0.14),
                        Color(red: 0.26, green: 0.24, blue: 0.22)
                    ],
                    startPoint: .topLeading,
                    endPoint: .bottomTrailing
                )
            )
        }

        return AnyShapeStyle(AppTheme.Colors.surfaceSoft)
    }

    private var membershipAvatar: some View {
        MembershipStatusAvatar(isActive: membershipSnapshot.entitlement.isActive)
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

    @ViewBuilder
    private var membershipStat: some View {
        if membershipSnapshot.entitlement.isActive {
            VStack(spacing: 8) {
                HStack(spacing: 5) {
                    Image(systemName: "checkmark.seal.fill")
                        .font(.system(size: 13, weight: .semibold))
                    Text("会员中")
                        .font(.system(size: 14, weight: .semibold))
                }
                .foregroundStyle(Color(red: 0.64, green: 0.43, blue: 0.16))
                .padding(.horizontal, 12)
                .frame(height: 30)
                .background(Color(red: 0.98, green: 0.94, blue: 0.86), in: Capsule())

                Text("已开通")
                    .font(AppTheme.Typography.label)
                    .foregroundStyle(AppTheme.Colors.textTertiary)
            }
            .frame(maxWidth: .infinity)
        } else {
            profileMetric(title: "体验", value: membershipMetricValue, suffix: membershipMetricSuffix)
        }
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

            profileMenuButton(icon: "app.badge", title: "个性图标") {
                openAppIconCenter()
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
                .stroke(.white.opacity(0.82), lineWidth: 1)
        )
        .shadow(color: AppTheme.Colors.shadow.opacity(0.30), radius: 24, x: 0, y: 12)
    }

    private func profileMenuButton(icon: String, title: String, action: @escaping () -> Void) -> some View {
        Button(action: action) {
            HStack(spacing: 16) {
                RoundedRectangle(cornerRadius: 14, style: .continuous)
                    .fill(AppTheme.Colors.surfaceSoft)
                    .frame(width: 36, height: 36)
                    .overlay {
                        Image(systemName: icon)
                            .font(.system(size: 15, weight: .medium))
                            .foregroundStyle(AppTheme.Colors.textSecondary)
                    }

                Text(title)
                    .font(.system(size: 15, weight: .medium))
                    .foregroundStyle(AppTheme.Colors.textPrimary)

                Spacer(minLength: 0)

                Image(systemName: "chevron.right")
                    .font(.system(size: 12, weight: .semibold))
                    .foregroundStyle(AppTheme.Colors.textTertiary)
            }
            .padding(.horizontal, 20)
            .frame(maxWidth: .infinity, minHeight: 64, alignment: .leading)
            .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
    }

    private var rowDivider: some View {
        Rectangle()
            .fill(AppTheme.Colors.divider)
            .frame(height: 1)
            .padding(.leading, 86)
            .padding(.trailing, 44)
    }

    private var footer: some View {
        Text("版本 1.0 · 安静地留下每一天")
            .font(AppTheme.Typography.caption)
            .foregroundStyle(AppTheme.Colors.textTertiary)
            .frame(maxWidth: .infinity)
            .padding(.top, 2)
    }

    private var membershipTitle: String {
        membershipSnapshot.entitlement.isActive ? "可撕日历会员" : "免费版"
    }

    private var membershipSubtitle: String {
        if membershipSnapshot.entitlement.isActive {
            if let expireAt = membershipSnapshot.entitlement.expireAt {
                return "有效期至 \(AppDateFormatting.yearMonthDay.string(from: expireAt))"
            }

            return "完整功能已解锁"
        }

        return "每日一撕、日历和提醒可用"
    }

    private var membershipActionTitle: String {
        membershipSnapshot.entitlement.isActive ? "会员" : "升级会员"
    }

    private var membershipMetricValue: String {
        membershipSnapshot.entitlement.isActive ? "已开通" : "免费"
    }

    private var membershipMetricSuffix: String {
        ""
    }

    private func openAnniversaryCenter() {
        if dependencies.membershipAccessService.canUseAnniversary(snapshot: membershipSnapshot) {
            router.showAnniversaryCenter()
        } else {
            preferencesStore.recordEvent(name: "feature_locked_trigger", detail: "anniversary")
            router.showMembershipPaywall(source: "profile_anniversary_locked")
        }
    }

    private func openAppIconCenter() {
        if dependencies.membershipAccessService.hasFullAccess(snapshot: membershipSnapshot) {
            router.showAppIconCenter()
        } else {
            preferencesStore.recordEvent(name: "feature_locked_trigger", detail: "app_icon")
            router.showMembershipPaywall(source: "profile_app_icon_locked")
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

private struct MembershipStatusAvatar: View {
    let isActive: Bool

    private var symbolName: String {
        isActive ? "crown.fill" : "person.fill"
    }

    private var symbolSize: CGFloat {
        isActive ? 25 : 23
    }

    private var symbolColor: Color {
        isActive ? Color(red: 0.95, green: 0.62, blue: 0.10) : AppTheme.Colors.textSecondary
    }

    private var glowColor: Color {
        isActive ? Color(red: 1.00, green: 0.76, blue: 0.18) : AppTheme.Colors.textTertiary
    }

    var body: some View {
        ZStack {
            RoundedRectangle(cornerRadius: 18, style: .continuous)
                .fill(
                    LinearGradient(
                        colors: [
                            AppTheme.Colors.surface,
                            AppTheme.Colors.surfaceSoft,
                            glowColor.opacity(isActive ? 0.18 : 0.08)
                        ],
                        startPoint: .topLeading,
                        endPoint: .bottomTrailing
                    )
                )
                .overlay(
                    RoundedRectangle(cornerRadius: 18, style: .continuous)
                        .stroke(.white.opacity(0.92), lineWidth: 1)
                )

            Circle()
                .fill(glowColor.opacity(isActive ? 0.18 : 0.08))
                .frame(width: 38, height: 38)
                .blur(radius: 1)

            Image(systemName: symbolName)
                .font(.system(size: symbolSize, weight: .semibold))
                .foregroundStyle(symbolColor)
                .shadow(color: glowColor.opacity(isActive ? 0.28 : 0.12), radius: 6, x: 0, y: 4)
        }
        .frame(width: 52, height: 52)
        .shadow(color: AppTheme.Colors.shadow.opacity(0.24), radius: 10, x: 0, y: 6)
        .accessibilityLabel(isActive ? "会员皇冠" : "非会员头像")
    }
}

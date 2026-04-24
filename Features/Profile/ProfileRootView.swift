import SwiftData
import SwiftUI

struct ProfileRootView: View {
    @EnvironmentObject private var dependencies: AppDependencies
    @EnvironmentObject private var router: AppRouter
    @EnvironmentObject private var preferencesStore: AppPreferencesStore

    @Query(sort: \Anniversary.targetDate) private var anniversaries: [Anniversary]
    @Query private var states: [UserCalendarState]
    @Query(sort: \CalendarBook.sortOrder) private var books: [CalendarBook]
    @Query(sort: \TearPageRecord.tornAt, order: .reverse) private var tearRecords: [TearPageRecord]

    private let calendar = Calendar.appGregorian

    private var state: UserCalendarState? {
        states.first
    }

    private var currentBook: CalendarBook? {
        dependencies.bookLibraryService.currentBook(state: state, books: books)
    }

    private var rewardStatus: BookRewardStatus {
        dependencies.bookLibraryService.rewardStatus(
            state: state,
            rewardBook: books.first(where: { $0.slug == DefaultBookSeed.rewardBookSlug })
        )
    }

    var body: some View {
        AppScaffold {
            profileTitleBar
            headerCard
            rewardProgressCard
            anniversariesCard
            settingsCard
        }
    }

    private var profileTitleBar: some View {
        HStack(alignment: .center) {
            Text("我的")
                .font(AppTheme.Typography.display(30, weight: .semibold))
                .foregroundStyle(AppTheme.Colors.ink)

            Spacer()

            Button {
                router.showReminderCenter()
            } label: {
                ZStack(alignment: .topTrailing) {
                    Image(systemName: "bell")
                        .font(.system(size: 23, weight: .regular))
                        .foregroundStyle(AppTheme.Colors.ink)

                    Circle()
                        .fill(preferencesStore.reminderEnabled ? AppTheme.Colors.primary : AppTheme.Colors.outline)
                        .frame(width: 6, height: 6)
                        .offset(x: 2, y: -2)
                }
            }
            .buttonStyle(.plain)
        }
        .padding(.top, 2)
    }

    private var headerCard: some View {
        HStack(alignment: .center, spacing: 16) {
            Circle()
                .fill(AppTheme.Colors.surfaceTint.opacity(0.65))
                .frame(width: 76, height: 76)
                .overlay(
                    Text(String((currentBook?.title ?? "纸").prefix(1)))
                        .font(AppTheme.Typography.display(28, weight: .semibold))
                        .foregroundStyle(AppTheme.Colors.primary)
                )

            VStack(alignment: .leading, spacing: 10) {
                Text(currentBook?.title ?? "素纸")
                    .font(AppTheme.Typography.ui(24, weight: .semibold))
                    .foregroundStyle(AppTheme.Colors.ink)

                Text("撕下的每一天，都是生活的注脚。")
                    .font(.subheadline)
                    .foregroundStyle(AppTheme.Colors.secondaryText)

                HStack(spacing: 18) {
                    profileInlineMetric(title: "撕下", value: "\(state?.completedPageCount ?? 0) 天")
                    Rectangle()
                        .fill(AppTheme.Colors.outline)
                        .frame(width: 1, height: 18)
                    profileInlineMetric(title: "活动本", value: "\(rewardStatus.progress) 页")
                }
            }

            Spacer()
        }
        .padding(.top, 14)
    }

    private var rewardProgressCard: some View {
        let ratio = Double(rewardStatus.progress) / Double(max(1, rewardStatus.total))

        return VStack(alignment: .leading, spacing: 15) {
            HStack(alignment: .top) {
                VStack(alignment: .leading, spacing: 8) {
                    HStack(spacing: 7) {
                        Text("90 天奖励计划")
                            .font(AppTheme.Typography.ui(19, weight: .semibold))
                            .foregroundStyle(AppTheme.Colors.ink)

                        Image(systemName: "info.circle")
                            .font(.caption)
                            .foregroundStyle(AppTheme.Colors.secondaryText)
                    }

                    Text(rewardStatus.isRedeemed ? "活动本已兑换，可去日历本页切换使用。" : "再坚持 \(rewardStatus.remaining) 天，可解锁特别版日历。")
                        .font(.subheadline)
                        .foregroundStyle(AppTheme.Colors.secondaryText)
                }

                Spacer()

                rewardPreview
            }

            GeometryReader { proxy in
                ZStack(alignment: .leading) {
                    Capsule(style: .continuous)
                        .fill(AppTheme.Colors.outline.opacity(0.75))

                    Capsule(style: .continuous)
                        .fill(AppTheme.Colors.primary)
                        .frame(width: proxy.size.width * CGFloat(ratio))
                }
            }
            .frame(height: 8)

            HStack {
                Text("7天")
                Spacer()
                Text("30天")
                Spacer()
                Text("60天")
                Spacer()
                Text("90天")
            }
            .font(.caption)
            .foregroundStyle(AppTheme.Colors.secondaryText)

            Button {
                router.selectedTab = .books
            } label: {
                Text("查看奖励")
                    .font(.subheadline.weight(.semibold))
                    .foregroundStyle(AppTheme.Colors.card)
                    .frame(maxWidth: .infinity)
                    .padding(.vertical, 13)
                    .background(AppTheme.Colors.ink, in: RoundedRectangle(cornerRadius: 14, style: .continuous))
            }
            .buttonStyle(.plain)
        }
        .padding(18)
        .background(AppTheme.Colors.card, in: RoundedRectangle(cornerRadius: 18, style: .continuous))
        .overlay(PaperGrain(opacity: 0.18))
        .overlay(
            RoundedRectangle(cornerRadius: 18, style: .continuous)
                .stroke(AppTheme.Colors.outline.opacity(0.70), lineWidth: 1)
        )
        .shadow(color: AppTheme.Colors.shadow.opacity(0.18), radius: 18, x: 0, y: 10)
    }

    private var rewardPreview: some View {
        VStack(spacing: 4) {
            RoundedRectangle(cornerRadius: 6, style: .continuous)
                .fill(BookVisualTheme.make(for: books.first(where: { $0.slug == DefaultBookSeed.rewardBookSlug })).headerGradient)
                .frame(width: 56, height: 62)
                .overlay(
                    Text("四时")
                        .font(.caption2.weight(.semibold))
                        .foregroundStyle(AppTheme.Colors.ink)
                )

            Text(rewardStatus.isRedeemed ? "已领取" : "\(rewardStatus.progress)/90")
                .font(.caption2)
                .foregroundStyle(AppTheme.Colors.secondaryText)
        }
    }

    private func profileInlineMetric(title: String, value: String) -> some View {
        HStack(alignment: .firstTextBaseline, spacing: 4) {
            Text(title)
                .font(.subheadline)
                .foregroundStyle(AppTheme.Colors.secondaryText)

            Text(value)
                .font(AppTheme.Typography.ui(18, weight: .semibold))
                .foregroundStyle(AppTheme.Colors.ink)
        }
    }

    private var anniversariesCard: some View {
        VStack(alignment: .leading, spacing: 10) {
            HStack {
                Text("纪念日")
                    .font(AppTheme.Typography.ui(20, weight: .semibold))
                    .foregroundStyle(AppTheme.Colors.ink)

                Spacer()

                Button {
                    router.showAnniversaryCenter()
                } label: {
                    HStack(spacing: 4) {
                        Text("全部")
                            .font(.subheadline)
                        Image(systemName: "chevron.right")
                            .font(.caption.weight(.semibold))
                    }
                    .foregroundStyle(AppTheme.Colors.secondaryText)
                }
                .buttonStyle(.plain)
            }

            Group {
                if anniversaries.isEmpty {
                    Text("还没有纪念日，先添加一个最重要的日期，今天页就会显示主倒数日。")
                        .font(.subheadline)
                        .foregroundStyle(AppTheme.Colors.secondaryText)
                        .frame(maxWidth: .infinity, alignment: .leading)
                        .padding(.vertical, 10)
                } else {
                    VStack(spacing: 0) {
                        ForEach(anniversaries.prefix(3)) { anniversary in
                            anniversaryRow(anniversary)

                            if anniversary.id != anniversaries.prefix(3).last?.id {
                                divider
                            }
                        }
                    }
                }
            }
            .padding(.horizontal, 14)
            .background(AppTheme.Colors.card, in: RoundedRectangle(cornerRadius: 14, style: .continuous))
            .overlay(RoundedRectangle(cornerRadius: 14).stroke(AppTheme.Colors.outline.opacity(0.65), lineWidth: 1))
        }
    }

    private func anniversaryRow(_ anniversary: Anniversary) -> some View {
        let delta = dayDelta(to: anniversary.targetDate)

        return HStack(spacing: 13) {
            Image(systemName: anniversary.isPinned ? "pin.fill" : "calendar")
                .font(.system(size: 17, weight: .medium))
                .foregroundStyle(AppTheme.Colors.primary)
                .frame(width: 28)

            Text(anniversary.title)
                .font(.subheadline.weight(.medium))
                .foregroundStyle(AppTheme.Colors.ink)

            Text(AppDateFormatting.monthDay.string(from: anniversary.targetDate))
                .font(.caption)
                .foregroundStyle(AppTheme.Colors.secondaryText)

            Spacer()

            Text(delta >= 0 ? "还有 \(delta) 天" : "已过去 \(abs(delta)) 天")
                .font(.caption)
                .foregroundStyle(AppTheme.Colors.secondaryText)
        }
        .padding(.vertical, 13)
    }

    private var settingsCard: some View {
        AppSurfaceCard(background: AppTheme.Colors.card, padding: 18) {
            VStack(spacing: 0) {
                Button {
                    router.showAnniversaryCenter()
                } label: {
                    settingsRow(icon: "calendar", title: "纪念日管理", subtitle: "\(anniversaries.count) 个日期")
                }
                .buttonStyle(.plain)

                divider

                Button {
                    router.showReminderCenter()
                } label: {
                    settingsRow(
                        icon: "bell.badge",
                        title: "提醒设置",
                        subtitle: preferencesStore.reminderEnabled
                            ? String(format: "每天 %02d:%02d", preferencesStore.reminderHour, preferencesStore.reminderMinute)
                            : "当前未开启提醒"
                    )
                }
                .buttonStyle(.plain)

                divider

                Button {
                    router.showProgressCenter()
                } label: {
                    settingsRow(icon: "medal", title: "完成页数", subtitle: "累计 \(state?.completedPageCount ?? 0) 页")
                }
                .buttonStyle(.plain)

                divider

                settingsRow(icon: "clock.arrow.circlepath", title: "最近完成", subtitle: latestRecordSubtitle)
            }
        }
    }

    private var divider: some View {
        Rectangle()
            .fill(AppTheme.Colors.outline.opacity(0.72))
            .frame(height: 1)
            .padding(.leading, 46)
    }

    private var latestRecordSubtitle: String {
        guard let latestRecord = tearRecords.first else {
            return "还没有完成记录"
        }

        return AppDateFormatting.yearMonthDay.string(from: latestRecord.date)
    }

    private func settingsRow(icon: String, title: String, subtitle: String?) -> some View {
        HStack(alignment: .top, spacing: 12) {
            Image(systemName: icon)
                .font(.system(size: 15, weight: .semibold))
                .foregroundStyle(AppTheme.Colors.ink)
                .frame(width: 28, height: 28)

            VStack(alignment: .leading, spacing: 4) {
                Text(title)
                    .font(.subheadline.weight(.semibold))
                    .foregroundStyle(AppTheme.Colors.ink)

                if let subtitle {
                    Text(subtitle)
                        .font(.footnote)
                        .foregroundStyle(AppTheme.Colors.secondaryText)
                }
            }

            Spacer()

            Image(systemName: "chevron.right")
                .font(.system(size: 13, weight: .semibold))
                .foregroundStyle(AppTheme.Colors.secondaryText)
        }
        .padding(.vertical, 13)
    }

    private func dayDelta(to targetDate: Date) -> Int {
        calendar.dateComponents(
            [.day],
            from: calendar.startOfDay(for: .now),
            to: calendar.startOfDay(for: targetDate)
        ).day ?? 0
    }
}

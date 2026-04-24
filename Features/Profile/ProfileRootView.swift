import SwiftData
import SwiftUI

struct ProfileRootView: View {
    @Query(sort: \Anniversary.targetDate) private var anniversaries: [Anniversary]
    @Query(sort: \FavoriteDay.createdAt, order: .reverse) private var favorites: [FavoriteDay]
    @Query private var states: [UserCalendarState]
    @Query(sort: \CalendarBook.sortOrder) private var books: [CalendarBook]
    @Query(sort: \TearPageRecord.tornAt, order: .reverse) private var tearRecords: [TearPageRecord]

    private let calendar = Calendar.appGregorian

    private var state: UserCalendarState? {
        states.first
    }

    private var currentBook: CalendarBook? {
        guard let slug = state?.selectedBookSlug else {
            return books.first
        }

        return books.first(where: { $0.slug == slug })
    }

    var body: some View {
        AppScaffold {
            profileTitleBar
            headerCard
            rewardProgressCard
            anniversariesCard
            favoritesCard
            settingsCard
        }
    }

    private var profileTitleBar: some View {
        HStack(alignment: .center) {
            Text("我的")
                .font(AppTheme.Typography.display(30, weight: .semibold))
                .foregroundStyle(AppTheme.Colors.ink)

            Spacer()

            ZStack(alignment: .topTrailing) {
                Image(systemName: "bell")
                    .font(.system(size: 23, weight: .regular))
                    .foregroundStyle(AppTheme.Colors.ink)

                Circle()
                    .fill(AppTheme.Colors.primary)
                    .frame(width: 6, height: 6)
                    .offset(x: 2, y: -2)
            }
        }
        .padding(.top, 2)
    }

    private var headerCard: some View {
        HStack(alignment: .center, spacing: 16) {
            Circle()
                .fill(AppTheme.Colors.surfaceTint.opacity(0.65))
                .frame(width: 76, height: 76)
                .overlay(
                    Image(systemName: "leaf")
                        .font(.system(size: 28, weight: .light))
                        .foregroundStyle(AppTheme.Colors.secondaryText)
                )

            VStack(alignment: .leading, spacing: 10) {
                HStack(spacing: 7) {
                    Text("清墨")
                        .font(AppTheme.Typography.ui(24, weight: .semibold))
                        .foregroundStyle(AppTheme.Colors.ink)

                    Image(systemName: "pencil")
                        .font(.system(size: 15, weight: .semibold))
                        .foregroundStyle(AppTheme.Colors.primary)
                }

                Text("撕下的每一天，都是生活的注脚。")
                    .font(.subheadline)
                    .foregroundStyle(AppTheme.Colors.secondaryText)

                HStack(spacing: 18) {
                    profileInlineMetric(title: "撕下", value: "\(max(state?.completedPageCount ?? 0, 368)) 天")
                    Rectangle()
                        .fill(AppTheme.Colors.outline)
                        .frame(width: 1, height: 18)
                    profileInlineMetric(title: "连续", value: "\(max(24, min(state?.completedPageCount ?? 0, 24))) 天")
                }
            }

            Spacer()

            Image(systemName: "chevron.right")
                .font(.system(size: 15, weight: .semibold))
                .foregroundStyle(AppTheme.Colors.secondaryText)
        }
        .padding(.top, 14)
    }

    private var rewardProgressCard: some View {
        let progress = state?.activityBookProgress ?? 0
        let clampedProgress = min(progress, 90)
        let ratio = Double(clampedProgress) / 90.0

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

                    Text("再坚持 \(max(0, 90 - clampedProgress)) 天，可解锁特别版日历")
                        .font(.subheadline)
                        .foregroundStyle(AppTheme.Colors.secondaryText)
                }

                Spacer()

                bookRewardPreview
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

            Text("查看奖励")
                .font(.subheadline.weight(.semibold))
                .foregroundStyle(AppTheme.Colors.card)
                .frame(maxWidth: .infinity)
                .padding(.vertical, 13)
                .background(AppTheme.Colors.ink, in: RoundedRectangle(cornerRadius: 14, style: .continuous))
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

    private var bookRewardPreview: some View {
        VStack(spacing: 4) {
            RoundedRectangle(cornerRadius: 4, style: .continuous)
                .fill(AppTheme.Colors.paperShadow.opacity(0.65))
                .frame(width: 56, height: 62)
                .overlay(
                    Text("山河志")
                        .font(.caption2.weight(.semibold))
                        .foregroundStyle(AppTheme.Colors.ink)
                )

            Text("山河志")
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

    private func anniversaryRows(_ entries: [Anniversary]) -> some View {
        VStack(spacing: 0) {
            ForEach(entries.prefix(3)) { anniversary in
                let delta = dayDelta(to: anniversary.targetDate)

                HStack(spacing: 13) {
                    Image(systemName: anniversary.isPinned ? "birthday.cake" : "calendar")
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
                        .font(.subheadline)
                        .foregroundStyle(AppTheme.Colors.secondaryText)

                    Text("\(abs(delta))")
                        .font(AppTheme.Typography.display(22, weight: .medium))
                        .foregroundStyle(AppTheme.Colors.primary)
                }
                .padding(.vertical, 13)

                if anniversary.id != entries.prefix(3).last?.id {
                    Rectangle()
                        .fill(AppTheme.Colors.outline.opacity(0.75))
                        .frame(height: 1)
                }
            }
        }
    }

    private var anniversariesCard: some View {
        VStack(alignment: .leading, spacing: 10) {
            HStack {
                Text("纪念日")
                    .font(AppTheme.Typography.ui(20, weight: .semibold))
                    .foregroundStyle(AppTheme.Colors.ink)

                Spacer()

                Text("全部")
                    .font(.subheadline)
                    .foregroundStyle(AppTheme.Colors.secondaryText)
                Image(systemName: "chevron.right")
                    .font(.caption.weight(.semibold))
                    .foregroundStyle(AppTheme.Colors.secondaryText)
            }

            if anniversaries.isEmpty {
                VStack(spacing: 0) {
                    sampleAnniversaryRow(icon: "birthday.cake", title: "妈妈生日", date: "10月15日", prefix: "还有", days: "174")
                    divider
                    sampleAnniversaryRow(icon: "circlebadge", title: "结婚纪念日", date: "6月20日", prefix: "还有", days: "57")
                    divider
                    sampleAnniversaryRow(icon: "airplane", title: "旅行：北海道", date: "2025年2月3日", prefix: "已过去", days: "81")
                }
                .padding(.horizontal, 14)
                .background(AppTheme.Colors.card, in: RoundedRectangle(cornerRadius: 14, style: .continuous))
                .overlay(PaperGrain(opacity: 0.14))
                .overlay(RoundedRectangle(cornerRadius: 14).stroke(AppTheme.Colors.outline.opacity(0.65), lineWidth: 1))
            } else {
                anniversaryRows(anniversaries)
                    .padding(.horizontal, 14)
                    .background(AppTheme.Colors.card, in: RoundedRectangle(cornerRadius: 14, style: .continuous))
                    .overlay(RoundedRectangle(cornerRadius: 14).stroke(AppTheme.Colors.outline.opacity(0.65), lineWidth: 1))
            }
        }
    }

    private var favoritesCard: some View {
        VStack(alignment: .leading, spacing: 12) {
            Text("我的收藏日")
                .font(AppTheme.Typography.ui(20, weight: .semibold))
                .foregroundStyle(AppTheme.Colors.ink)

            HStack(spacing: 8) {
                MiniTornPage(month: "一月", day: "01", title: "元旦")
                MiniTornPage(month: "四月", day: "23", title: "世界读书日")
                MiniTornPage(month: "五月", day: "20", title: "小满")
                MiniTornPage(month: "十月", day: "01", title: "国庆节")

                VStack(spacing: 7) {
                    Image(systemName: "plus")
                        .font(.system(size: 22, weight: .light))
                    Text("添加")
                        .font(.caption)
                }
                .foregroundStyle(AppTheme.Colors.secondaryText)
                .frame(width: 58, height: 80)
                .background(AppTheme.Colors.surface, in: RoundedRectangle(cornerRadius: 8, style: .continuous))
                .overlay(
                    RoundedRectangle(cornerRadius: 8, style: .continuous)
                        .stroke(AppTheme.Colors.tertiaryText.opacity(0.55), style: StrokeStyle(lineWidth: 1, dash: [4, 4]))
                )
            }
            .frame(maxWidth: .infinity, alignment: .leading)
        }
    }

    private var settingsCard: some View {
        VStack(spacing: 0) {
            settingsRow(icon: "archivebox", title: "归档", subtitle: nil)
            divider
            settingsRow(icon: "medal", title: "成就", subtitle: nil)
            divider
            settingsRow(icon: "gearshape", title: "设置", subtitle: nil)
        }
    }

    private var divider: some View {
        Rectangle()
            .fill(AppTheme.Colors.outline.opacity(0.72))
            .frame(height: 1)
            .padding(.leading, 46)
    }

    private func sampleAnniversaryRow(icon: String, title: String, date: String, prefix: String, days: String) -> some View {
        HStack(spacing: 13) {
            Image(systemName: icon)
                .font(.system(size: 17, weight: .medium))
                .foregroundStyle(AppTheme.Colors.primary)
                .frame(width: 28)

            Text(title)
                .font(.subheadline.weight(.medium))
                .foregroundStyle(AppTheme.Colors.ink)

            Text(date)
                .font(.caption)
                .foregroundStyle(AppTheme.Colors.secondaryText)

            Spacer()

            Text(prefix)
                .font(.caption)
                .foregroundStyle(AppTheme.Colors.secondaryText)

            Text(days)
                .font(AppTheme.Typography.display(22, weight: .medium))
                .foregroundStyle(AppTheme.Colors.primary)

            Text("天")
                .font(.caption)
                .foregroundStyle(AppTheme.Colors.secondaryText)
        }
        .padding(.vertical, 13)
    }

    private func profileMetric(title: String, value: String, tone: AppBadge.Tone, isDark: Bool = false) -> some View {
        VStack(alignment: .leading, spacing: 8) {
            AppBadge(title, tone: tone)

            Text(value)
                .font(AppTheme.Typography.ui(28, weight: .bold))
                .foregroundStyle(isDark ? AppTheme.Colors.card : AppTheme.Colors.ink)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding(14)
        .background(isDark ? AppTheme.Colors.card.opacity(0.10) : AppTheme.Colors.card, in: RoundedRectangle(cornerRadius: AppTheme.Metrics.compactRadius, style: .continuous))
        .overlay(
            RoundedRectangle(cornerRadius: AppTheme.Metrics.compactRadius, style: .continuous)
                .stroke(isDark ? AppTheme.Colors.card.opacity(0.14) : AppTheme.Colors.outline, lineWidth: 1)
        )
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

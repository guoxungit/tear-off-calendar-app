import SwiftData
import SwiftUI

struct ArchiveDetailView: View {
    @Environment(\.dismiss) private var dismiss
    @EnvironmentObject private var dependencies: AppDependencies

    @Query(sort: \TearPageRecord.date, order: .reverse) private var tearRecords: [TearPageRecord]
    @Query(sort: \Anniversary.targetDate) private var anniversaries: [Anniversary]

    let date: Date

    private let calendar = Calendar.appGregorian

    private var normalizedDate: Date {
        calendar.startOfDay(for: date)
    }

    private var dayContent: DayContent {
        dependencies.dayContentService.makeContent(for: normalizedDate)
    }

    private var record: TearPageRecord? {
        let key = CalendarDay.dayKey(for: normalizedDate, calendar: calendar)
        return tearRecords.first(where: { $0.dayKey == key })
    }

    private var featuredAnniversary: FeaturedAnniversary? {
        dependencies.featuredAnniversaryService.selectFeaturedAnniversary(
            from: anniversaries,
            on: normalizedDate
        )
    }

    var body: some View {
        AppScaffold {
            archiveHeroCard
            archiveContentCard

            if let featuredAnniversary {
                anniversaryCard(featuredAnniversary)
            }
        }
        .navigationTitle("归档详情")
        .navigationBarTitleDisplayMode(.inline)
        .toolbar {
            ToolbarItem(placement: .topBarTrailing) {
                Button("关闭") {
                    dismiss()
                }
                .font(.subheadline.weight(.semibold))
            }
        }
    }

    private var archiveHeroCard: some View {
        AppSurfaceCard(background: AppTheme.Colors.paper) {
            HStack(alignment: .top, spacing: 18) {
                VStack(spacing: 4) {
                    Text(dayContent.monthText)
                        .font(.caption.weight(.semibold))
                        .foregroundStyle(AppTheme.Colors.secondaryText)

                    Text(dayContent.dayNumberText)
                        .font(AppTheme.Typography.display(52, weight: .semibold))
                        .foregroundStyle(AppTheme.Colors.primary)

                    Text(dayContent.weekdayText)
                        .font(.subheadline.weight(.semibold))
                        .foregroundStyle(AppTheme.Colors.ink)
                }
                .frame(width: 96)

                VStack(alignment: .leading, spacing: 10) {
                    HStack {
                        AppBadge(record == nil ? "未归档" : "已归档", tone: record == nil ? .muted : .success, icon: record == nil ? "calendar.badge.exclamationmark" : "checkmark.seal.fill")

                        if let record {
                            AppBadge(sourceTitle(for: record.source), tone: sourceTone(for: record.source))
                        }
                    }

                    Text(AppDateFormatting.yearMonthDay.string(from: normalizedDate))
                        .font(AppTheme.Typography.ui(21, weight: .semibold))
                        .foregroundStyle(AppTheme.Colors.ink)

                    Text(dayContent.lunarText)
                        .font(.subheadline)
                        .foregroundStyle(AppTheme.Colors.secondaryText)

                    if let record {
                        Text("撕页时间 · \(AppDateFormatting.monthDay.string(from: record.tornAt))")
                            .font(.caption)
                            .foregroundStyle(AppTheme.Colors.secondaryText)
                    } else {
                        Text("这一天还没有正式进入归档，可先回到今天页完成撕页。")
                            .font(.caption)
                            .foregroundStyle(AppTheme.Colors.secondaryText)
                    }
                }
            }
        }
    }

    private var archiveContentCard: some View {
        AppSurfaceCard(background: AppTheme.Colors.card) {
            VStack(alignment: .leading, spacing: 16) {
                VStack(alignment: .leading, spacing: 6) {
                    Text(dayContent.specialMoment.title)
                        .font(AppTheme.Typography.ui(20, weight: .semibold))
                        .foregroundStyle(AppTheme.Colors.ink)

                    Text(dayContent.specialMoment.detail)
                        .font(.subheadline)
                        .foregroundStyle(AppTheme.Colors.secondaryText)
                }

                Rectangle()
                    .fill(AppTheme.Colors.outline.opacity(0.7))
                    .frame(height: 1)

                archiveLine(title: "宜", value: dayContent.almanac.good.replacingOccurrences(of: "\n", with: " / "))
                archiveLine(title: "忌", value: dayContent.almanac.avoid.replacingOccurrences(of: "\n", with: " / "))

                VStack(alignment: .leading, spacing: 8) {
                    Text("今日一句")
                        .font(.caption.weight(.semibold))
                        .foregroundStyle(AppTheme.Colors.secondaryText)

                    Text(dayContent.quote.text)
                        .font(.footnote)
                        .foregroundStyle(AppTheme.Colors.ink)

                    if let author = dayContent.quote.author {
                        Text("—— \(author)")
                            .font(.caption2)
                            .foregroundStyle(AppTheme.Colors.secondaryText)
                    }
                }
            }
        }
    }

    private func anniversaryCard(_ featuredAnniversary: FeaturedAnniversary) -> some View {
        AppSurfaceCard(background: AppTheme.Colors.card) {
            VStack(alignment: .leading, spacing: 10) {
                Text("最近纪念日")
                    .font(.caption.weight(.semibold))
                    .foregroundStyle(AppTheme.Colors.secondaryText)

                Text(featuredAnniversary.title)
                    .font(AppTheme.Typography.ui(20, weight: .semibold))
                    .foregroundStyle(AppTheme.Colors.ink)

                Text(featuredAnniversary.supporting)
                    .font(.subheadline)
                    .foregroundStyle(AppTheme.Colors.secondaryText)
            }
        }
    }

    private func archiveLine(title: String, value: String) -> some View {
        HStack(alignment: .top, spacing: 12) {
            Text(title)
                .font(.caption.weight(.semibold))
                .foregroundStyle(AppTheme.Colors.primary)
                .frame(width: 22, alignment: .leading)

            Text(value)
                .font(.footnote)
                .foregroundStyle(AppTheme.Colors.secondaryText)
                .fixedSize(horizontal: false, vertical: true)
        }
    }

    private func sourceTitle(for source: TearPageRecordSource) -> String {
        switch source {
        case .today:
            "当天撕下"
        case .catchUp:
            "补撕归档"
        }
    }

    private func sourceTone(for source: TearPageRecordSource) -> AppBadge.Tone {
        switch source {
        case .today:
            .success
        case .catchUp:
            .warning
        }
    }
}

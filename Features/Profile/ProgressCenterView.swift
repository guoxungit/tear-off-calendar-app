import SwiftData
import SwiftUI

struct ProgressCenterView: View {
    @Environment(\.dismiss) private var dismiss
    @EnvironmentObject private var dependencies: AppDependencies
    @EnvironmentObject private var preferencesStore: AppPreferencesStore

    @Query private var states: [UserCalendarState]
    @Query(sort: \TearPageRecord.tornAt, order: .reverse) private var tearRecords: [TearPageRecord]
    @Query(sort: \CalendarBook.sortOrder) private var books: [CalendarBook]

    private var state: UserCalendarState? {
        states.first
    }

    private var rewardStatus: BookRewardStatus {
        dependencies.bookLibraryService.rewardStatus(
            state: state,
            rewardBook: books.first(where: { $0.slug == DefaultBookSeed.rewardBookSlug })
        )
    }

    var body: some View {
        NavigationStack {
            AppScaffold {
                AppSectionHeader(
                    "完成页数",
                    subtitle: "这里收拢累计完成、活动本进度和关键埋点记录。"
                ) {
                    AppBadge("\(state?.completedPageCount ?? 0) 页", tone: .success, icon: "checkmark.seal.fill")
                }

                statsGrid
                recentProgressCard
                eventsCard
            }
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
    }

    private var statsGrid: some View {
        HStack(spacing: 12) {
            progressCard(title: "累计完成", value: "\(state?.completedPageCount ?? 0)", subtitle: "已撕页数")
            progressCard(title: "活动本", value: "\(rewardStatus.progress)", subtitle: rewardStatus.isRedeemed ? "已兑换" : "当前进度")
        }
    }

    private var recentProgressCard: some View {
        AppSurfaceCard(background: AppTheme.Colors.card) {
            VStack(alignment: .leading, spacing: 10) {
                Text("最近一页")
                    .font(.caption.weight(.semibold))
                    .foregroundStyle(AppTheme.Colors.secondaryText)

                if let latestRecord = tearRecords.first {
                    Text(AppDateFormatting.yearMonthDay.string(from: latestRecord.date))
                        .font(AppTheme.Typography.ui(21, weight: .semibold))
                        .foregroundStyle(AppTheme.Colors.ink)

                    Text(latestRecord.source == .today ? "当天完成" : "由补撕链路完成")
                        .font(.subheadline)
                        .foregroundStyle(AppTheme.Colors.secondaryText)
                } else {
                    Text("还没有完成记录")
                        .font(.subheadline.weight(.semibold))
                        .foregroundStyle(AppTheme.Colors.ink)

                    Text("完成第一次撕页后，这里会显示最近一页。")
                        .font(.subheadline)
                        .foregroundStyle(AppTheme.Colors.secondaryText)
                }
            }
        }
    }

    private var eventsCard: some View {
        AppSurfaceCard(background: AppTheme.Colors.card) {
            VStack(alignment: .leading, spacing: 10) {
                Text("关键埋点")
                    .font(.caption.weight(.semibold))
                    .foregroundStyle(AppTheme.Colors.secondaryText)

                if preferencesStore.eventLog.isEmpty {
                    Text("还没有关键事件记录。完成首次撕页、添加纪念日或购买主题后，这里会开始累积。")
                        .font(.subheadline)
                        .foregroundStyle(AppTheme.Colors.secondaryText)
                } else {
                    ForEach(preferencesStore.eventLog.prefix(6)) { event in
                        VStack(alignment: .leading, spacing: 3) {
                            Text(event.name)
                                .font(.subheadline.weight(.semibold))
                                .foregroundStyle(AppTheme.Colors.ink)

                            Text(event.detail ?? AppDateFormatting.yearMonthDay.string(from: event.timestamp))
                                .font(.footnote)
                                .foregroundStyle(AppTheme.Colors.secondaryText)
                        }

                        if event.id != preferencesStore.eventLog.prefix(6).last?.id {
                            Divider()
                        }
                    }
                }
            }
        }
    }

    private func progressCard(title: String, value: String, subtitle: String) -> some View {
        AppSurfaceCard(background: AppTheme.Colors.card, padding: 16) {
            VStack(alignment: .leading, spacing: 8) {
                Text(title)
                    .font(.caption.weight(.semibold))
                    .foregroundStyle(AppTheme.Colors.secondaryText)

                Text(value)
                    .font(AppTheme.Typography.display(30, weight: .semibold))
                    .foregroundStyle(AppTheme.Colors.ink)

                Text(subtitle)
                    .font(.footnote)
                    .foregroundStyle(AppTheme.Colors.secondaryText)
            }
        }
    }
}

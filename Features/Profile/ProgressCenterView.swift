import SwiftData
import SwiftUI

struct ProgressCenterView: View {
    @Environment(\.dismiss) private var dismiss
    @EnvironmentObject private var dependencies: AppDependencies
    @EnvironmentObject private var preferencesStore: AppPreferencesStore

    @Query private var states: [UserCalendarState]
    @Query(sort: \TearPageRecord.tornAt, order: .reverse) private var tearRecords: [TearPageRecord]

    private var state: UserCalendarState? {
        states.first
    }

    var body: some View {
        NavigationStack {
            AppScaffold {
                AppSectionHeader(
                    "完成页数",
                    subtitle: "这里记录你已经亲手留下的那些日子。"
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
            progressCard(title: "最近七天", value: "\(recentSevenDayCount)", subtitle: "完成天数")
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

                    Text(latestRecord.source == .today ? "当天留下" : "后来补回来的这一页")
                        .font(.subheadline)
                        .foregroundStyle(AppTheme.Colors.secondaryText)
                } else {
                    Text("还没有留下第一页")
                        .font(.subheadline.weight(.semibold))
                        .foregroundStyle(AppTheme.Colors.ink)

                    Text("完成第一次撕页后，这里会出现最近留下的那一页。")
                        .font(.subheadline)
                        .foregroundStyle(AppTheme.Colors.secondaryText)
                }
            }
        }
    }

    private var eventsCard: some View {
        AppSurfaceCard(background: AppTheme.Colors.card) {
            VStack(alignment: .leading, spacing: 10) {
                Text("最近动静")
                    .font(.caption.weight(.semibold))
                    .foregroundStyle(AppTheme.Colors.secondaryText)

                if preferencesStore.eventLog.isEmpty {
                    Text("这里还很安静。等你撕下第一页、添加纪念日或打开会员后，记录会慢慢出现。")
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

    private var recentSevenDayCount: Int {
        let today = Calendar.appGregorian.startOfDay(for: dependencies.dateProvider.now())
        let recentKeys = (0..<7).compactMap {
            Calendar.appGregorian.date(byAdding: .day, value: -$0, to: today)
        }.map {
            CalendarDay.dayKey(for: $0, calendar: .appGregorian)
        }

        let completedKeys = Set(tearRecords.map(\.dayKey))
        return recentKeys.filter { completedKeys.contains($0) }.count
    }
}

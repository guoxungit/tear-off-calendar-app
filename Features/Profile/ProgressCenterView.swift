import SwiftData
import SwiftUI

struct ProgressCenterView: View {
    @Environment(\.dismiss) private var dismiss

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
                    subtitle: "这里先收拢 MVP 阶段最核心的完成统计。"
                ) {
                    AppBadge("\(state?.completedPageCount ?? 0) 页", tone: .success, icon: "checkmark.seal.fill")
                }

                statsGrid
                recentProgressCard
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
            progressCard(title: "活动本", value: "\(state?.activityBookProgress ?? 0)", subtitle: "当前进度")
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

import SwiftData
import SwiftUI

struct ArchiveCenterView: View {
    @Environment(\.dismiss) private var dismiss
    @EnvironmentObject private var dependencies: AppDependencies

    @Query(sort: \TearPageRecord.date, order: .reverse) private var tearRecords: [TearPageRecord]

    let initialFocusDate: Date?

    private let calendar = Calendar.appGregorian

    var body: some View {
        NavigationStack {
            AppScaffold {
                AppSectionHeader(
                    "归档",
                    subtitle: tearRecords.isEmpty
                        ? "完成撕页后，这里会按时间顺序收纳每一页。"
                        : "最近撕下的每一天都会留在这里，方便回看。"
                ) {
                    AppBadge("\(tearRecords.count) 页", tone: .muted, icon: "tray.full")
                }

                if let initialFocusDate, containsRecord(for: initialFocusDate) {
                    focusedArchiveCard(for: initialFocusDate)
                }

                if tearRecords.isEmpty {
                    emptyState
                } else {
                    archiveTimeline
                }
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
            .navigationDestination(for: Date.self) { date in
                ArchiveDetailView(date: date)
            }
        }
    }

    private var archiveTimeline: some View {
        VStack(spacing: 10) {
            ForEach(tearRecords) { record in
                NavigationLink(value: record.date) {
                    archiveRow(for: record)
                }
                .buttonStyle(.plain)
            }
        }
    }

    private var emptyState: some View {
        AppSurfaceCard(background: AppTheme.Colors.card) {
            VStack(alignment: .leading, spacing: 10) {
                Text("还没有归档")
                    .font(AppTheme.Typography.ui(19, weight: .semibold))
                    .foregroundStyle(AppTheme.Colors.ink)

                Text("去今天页亲手撕下第一张纸页，归档会从那一刻开始。")
                    .font(.subheadline)
                    .foregroundStyle(AppTheme.Colors.secondaryText)
            }
        }
    }

    private func focusedArchiveCard(for date: Date) -> some View {
        let content = dependencies.dayContentService.makeContent(for: date)

        return AppSurfaceCard(background: AppTheme.Colors.paper) {
            VStack(alignment: .leading, spacing: 12) {
                HStack {
                    Text("当前定位")
                        .font(.caption.weight(.semibold))
                        .foregroundStyle(AppTheme.Colors.secondaryText)

                    Spacer()

                    AppBadge("刚完成", tone: .success, icon: "checkmark.seal.fill")
                }

                NavigationLink(value: date) {
                    HStack(alignment: .top, spacing: 12) {
                        VStack(alignment: .leading, spacing: 4) {
                            Text(AppDateFormatting.yearMonthDay.string(from: date))
                                .font(AppTheme.Typography.ui(20, weight: .semibold))
                                .foregroundStyle(AppTheme.Colors.ink)

                            Text(content.specialMoment.title)
                                .font(.subheadline.weight(.semibold))
                                .foregroundStyle(AppTheme.Colors.primary)

                            Text(content.quote.text)
                                .font(.footnote)
                                .foregroundStyle(AppTheme.Colors.secondaryText)
                                .lineLimit(2)
                        }

                        Spacer(minLength: 12)

                        Image(systemName: "chevron.right")
                            .font(.system(size: 13, weight: .semibold))
                            .foregroundStyle(AppTheme.Colors.secondaryText)
                    }
                }
                .buttonStyle(.plain)
            }
        }
    }

    private func archiveRow(for record: TearPageRecord) -> some View {
        let content = dependencies.dayContentService.makeContent(for: record.date)

        return AppSurfaceCard(background: AppTheme.Colors.card, padding: 16) {
            HStack(alignment: .top, spacing: 14) {
                VStack(spacing: 4) {
                    Text(content.monthText)
                        .font(.caption2.weight(.semibold))
                        .foregroundStyle(AppTheme.Colors.secondaryText)

                    Text(content.dayNumberText)
                        .font(AppTheme.Typography.display(30, weight: .semibold))
                        .foregroundStyle(AppTheme.Colors.ink)
                }
                .frame(width: 54)

                VStack(alignment: .leading, spacing: 6) {
                    HStack {
                        Text(content.specialMoment.title)
                            .font(.subheadline.weight(.semibold))
                            .foregroundStyle(AppTheme.Colors.ink)

                        Spacer(minLength: 8)

                        AppBadge(sourceTitle(for: record.source), tone: sourceTone(for: record.source))
                    }

                    Text(AppDateFormatting.yearMonthDay.string(from: record.date))
                        .font(.caption)
                        .foregroundStyle(AppTheme.Colors.secondaryText)

                    Text(content.quote.text)
                        .font(.footnote)
                        .foregroundStyle(AppTheme.Colors.secondaryText)
                        .lineLimit(2)
                }
            }
        }
    }

    private func containsRecord(for date: Date) -> Bool {
        let dayKey = CalendarDay.dayKey(for: date, calendar: calendar)
        return tearRecords.contains(where: { $0.dayKey == dayKey })
    }

    private func sourceTitle(for source: TearPageRecordSource) -> String {
        switch source {
        case .today:
            "当天"
        case .catchUp:
            "补撕"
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

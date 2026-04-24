import SwiftData
import SwiftUI

struct CalendarRootView: View {
    private enum DisplayMode: String, CaseIterable, Identifiable {
        case month = "月视图"
        case year = "年视图"

        var id: String { rawValue }
    }

    private enum DayStatus {
        case inactive
        case torn
        case pending
        case today
        case future
    }

    @EnvironmentObject private var dependencies: AppDependencies
    @EnvironmentObject private var router: AppRouter

    @Query private var states: [UserCalendarState]
    @Query(sort: \CalendarBook.sortOrder) private var books: [CalendarBook]
    @Query(sort: \TearPageRecord.date, order: .forward) private var tearRecords: [TearPageRecord]

    @State private var displayMode: DisplayMode = .month
    @State private var displayedMonthDate: Date = Calendar.appGregorian.startOfDay(for: .now)

    private let calendar = Calendar.appGregorian
    private let browseService = CalendarBrowseService(calendar: .appGregorian)

    private var snapshot: CalendarDashboardSnapshot {
        dependencies.stateQueryService.makeSnapshot(
            currentDate: dependencies.dateProvider.now(),
            state: states.first,
            books: books
        )
    }

    private var currentDate: Date {
        calendar.startOfDay(for: snapshot.currentDate)
    }

    private var displayedMonthAnchor: Date {
        browseService.startOfMonth(for: displayedMonthDate)
    }

    private var displayedSummaryDate: Date {
        if calendar.isDate(displayedMonthAnchor, equalTo: currentDate, toGranularity: .month) {
            return currentDate
        }

        return displayedMonthAnchor
    }

    private var dayContent: DayContent {
        dependencies.dayContentService.makeContent(for: displayedSummaryDate)
    }

    private var currentMonthSummary: (completed: Int, total: Int, progress: Double, progressText: String) {
        monthSummary(for: displayedMonthAnchor)
    }

    private var yearSummary: (completed: Int, total: Int) {
        let months = browseService.monthsInYear(containing: displayedMonthAnchor)
        return months.reduce(into: (completed: 0, total: 0)) { partial, month in
            let summary = monthSummary(for: month)
            partial.completed += summary.completed
            partial.total += summary.total
        }
    }

    private var completedDayKeys: Set<String> {
        Set(tearRecords.map(\.dayKey))
    }

    private var monthGrid: [Date?] {
        browseService.monthGrid(for: displayedMonthAnchor)
    }

    private var recentArchiveDates: [Date] {
        if tearRecords.isEmpty == false {
            return Array(tearRecords.map(\.date).suffix(3).reversed())
        }

        guard let lastTearOffDate = snapshot.lastTearOffDate else {
            return []
        }

        let availableCount = min(3, snapshot.completedPageCount)
        return (0..<availableCount).compactMap { offset in
            calendar.date(byAdding: .day, value: -offset, to: lastTearOffDate)
        }
    }

    var body: some View {
        AppScaffold {
            calendarHeader
            displayModePicker

            if displayMode == .month {
                monthBoard
                calendarSummaryCard
            } else {
                yearBoard
            }

            archiveCard
        }
        .task {
            displayedMonthDate = browseService.startOfMonth(for: currentDate)
        }
    }

    private var calendarHeader: some View {
        HStack(alignment: .center) {
            VStack(alignment: .leading, spacing: 4) {
                Text("日历")
                    .font(AppTheme.Typography.display(27, weight: .semibold))
                    .foregroundStyle(AppTheme.Colors.ink)

                Text(displayMode == .month ? AppDateFormatting.monthYear.string(from: displayedMonthAnchor) : "\(calendar.component(.year, from: displayedMonthAnchor)) 年总览")
                    .font(.caption)
                    .foregroundStyle(AppTheme.Colors.secondaryText)
            }

            Spacer()

            Button {
                resetToToday()
            } label: {
                Text("今天")
                    .font(.subheadline.weight(.semibold))
                    .foregroundStyle(AppTheme.Colors.primary)
                    .padding(.horizontal, 12)
                    .padding(.vertical, 8)
                    .background(AppTheme.Colors.card, in: Capsule())
                    .overlay(
                        Capsule()
                            .stroke(AppTheme.Colors.outline.opacity(0.7), lineWidth: 1)
                    )
            }
            .buttonStyle(.plain)
        }
        .padding(.top, 2)
    }

    private var displayModePicker: some View {
        HStack(spacing: 8) {
            ForEach(DisplayMode.allCases) { mode in
                Button {
                    withAnimation(.easeInOut(duration: 0.18)) {
                        displayMode = mode
                    }
                } label: {
                    Text(mode.rawValue)
                        .font(.subheadline.weight(displayMode == mode ? .semibold : .medium))
                        .foregroundStyle(displayMode == mode ? AppTheme.Colors.card : AppTheme.Colors.secondaryText)
                        .frame(maxWidth: .infinity)
                        .padding(.vertical, 10)
                        .background(displayMode == mode ? AppTheme.Colors.ink : AppTheme.Colors.surfaceTint.opacity(0.55), in: RoundedRectangle(cornerRadius: 14, style: .continuous))
                }
                .buttonStyle(.plain)
            }
        }
        .padding(5)
        .background(AppTheme.Colors.card, in: RoundedRectangle(cornerRadius: 18, style: .continuous))
        .overlay(
            RoundedRectangle(cornerRadius: 18, style: .continuous)
                .stroke(AppTheme.Colors.outline.opacity(0.65), lineWidth: 1)
        )
    }

    private var monthBoard: some View {
        VStack(spacing: 24) {
            HStack {
                Button {
                    displayedMonthDate = browseService.shiftMonth(displayedMonthAnchor, by: -1)
                } label: {
                    AppIconButton(systemName: "chevron.left")
                        .scaleEffect(0.82)
                }
                .buttonStyle(.plain)

                Spacer()

                Text(AppDateFormatting.monthYear.string(from: displayedMonthAnchor))
                    .font(AppTheme.Typography.display(18, weight: .medium))
                    .foregroundStyle(AppTheme.Colors.ink)

                Spacer()

                Button {
                    displayedMonthDate = browseService.shiftMonth(displayedMonthAnchor, by: 1)
                } label: {
                    AppIconButton(systemName: "chevron.right")
                        .scaleEffect(0.82)
                }
                .buttonStyle(.plain)
            }
            .padding(.horizontal, 8)

            HStack {
                ForEach(["日", "一", "二", "三", "四", "五", "六"], id: \.self) { symbol in
                    Text(symbol)
                        .font(.caption2.weight(.semibold))
                        .foregroundStyle(AppTheme.Colors.tertiaryText)
                        .frame(maxWidth: .infinity)
                }
            }

            LazyVGrid(columns: Array(repeating: GridItem(.flexible(), spacing: 6), count: 7), spacing: 12) {
                ForEach(Array(monthGrid.enumerated()), id: \.offset) { _, date in
                    if let date {
                        Button {
                            router.showArchiveDetail(for: date)
                        } label: {
                            dayCell(for: date)
                        }
                        .buttonStyle(.plain)
                        .disabled(status(for: date) == .future)
                    } else {
                        Color.clear
                            .frame(height: 54)
                    }
                }
            }
        }
        .padding(.top, 16)
        .padding(.horizontal, 8)
    }

    private var yearBoard: some View {
        AppSurfaceCard(background: AppTheme.Colors.paper) {
            VStack(alignment: .leading, spacing: 18) {
                HStack {
                    Button {
                        displayedMonthDate = browseService.shiftYear(displayedMonthAnchor, by: -1)
                    } label: {
                        AppIconButton(systemName: "chevron.left")
                            .scaleEffect(0.82)
                    }
                    .buttonStyle(.plain)

                    Spacer()

                    Text("\(calendar.component(.year, from: displayedMonthAnchor)) 年")
                        .font(AppTheme.Typography.ui(22, weight: .semibold))
                        .foregroundStyle(AppTheme.Colors.ink)

                    Spacer()

                    Button {
                        displayedMonthDate = browseService.shiftYear(displayedMonthAnchor, by: 1)
                    } label: {
                        AppIconButton(systemName: "chevron.right")
                            .scaleEffect(0.82)
                    }
                    .buttonStyle(.plain)
                }

                Text("点击月份可下钻到对应月视图。")
                    .font(.subheadline)
                    .foregroundStyle(AppTheme.Colors.secondaryText)

                LazyVGrid(columns: [GridItem(.flexible()), GridItem(.flexible())], spacing: 12) {
                    ForEach(browseService.monthsInYear(containing: displayedMonthAnchor), id: \.self) { month in
                        let summary = monthSummary(for: month)

                        Button {
                            displayedMonthDate = month
                            displayMode = .month
                        } label: {
                            VStack(alignment: .leading, spacing: 10) {
                                HStack {
                                    Text(AppDateFormatting.monthTitle.string(from: month))
                                        .font(AppTheme.Typography.ui(18, weight: .semibold))
                                        .foregroundStyle(AppTheme.Colors.ink)

                                    Spacer()

                                    if calendar.isDate(month, equalTo: currentDate, toGranularity: .month) {
                                        AppBadge("当前", tone: .info)
                                    }
                                }

                                Text("\(summary.completed) / \(summary.total) 页")
                                    .font(.subheadline.weight(.medium))
                                    .foregroundStyle(AppTheme.Colors.secondaryText)

                                ProgressView(value: summary.progress)
                                    .tint(AppTheme.Colors.primary)

                                Text(summary.progressText)
                                    .font(.caption)
                                    .foregroundStyle(AppTheme.Colors.tertiaryText)
                                    .frame(maxWidth: .infinity, alignment: .leading)
                            }
                            .padding(14)
                            .frame(maxWidth: .infinity, alignment: .leading)
                            .background(AppTheme.Colors.card, in: RoundedRectangle(cornerRadius: AppTheme.Metrics.compactRadius, style: .continuous))
                            .overlay(
                                RoundedRectangle(cornerRadius: AppTheme.Metrics.compactRadius, style: .continuous)
                                    .stroke(AppTheme.Colors.outline, lineWidth: 1)
                            )
                        }
                        .buttonStyle(.plain)
                    }
                }

                HStack(spacing: 0) {
                    statBlock(value: "\(yearSummary.completed)", label: "全年已撕")
                    dividerLine
                    statBlock(value: "\(yearSummary.total)", label: "全年总页")
                }
            }
        }
    }

    private var calendarSummaryCard: some View {
        VStack(alignment: .leading, spacing: 16) {
            HStack(alignment: .top) {
                VStack(alignment: .leading, spacing: 4) {
                    HStack(spacing: 7) {
                        Circle()
                            .fill(AppTheme.Colors.primary)
                            .frame(width: 6, height: 6)

                        Text(dayContent.specialMoment.title)
                            .font(AppTheme.Typography.ui(16, weight: .semibold))
                            .foregroundStyle(AppTheme.Colors.ink)
                    }

                    Text(dayContent.specialMoment.kind.displayName)
                        .font(.caption2)
                        .foregroundStyle(AppTheme.Colors.tertiaryText)
                }

                Spacer()

                Text(AppDateFormatting.monthDay.string(from: displayedSummaryDate))
                    .font(.subheadline)
                    .foregroundStyle(AppTheme.Colors.secondaryText)
            }

            Text(dayContent.specialMoment.detail)
                .font(.footnote)
                .foregroundStyle(AppTheme.Colors.secondaryText)

            Rectangle()
                .fill(AppTheme.Colors.outline.opacity(0.68))
                .frame(height: 1)

            HStack(spacing: 0) {
                statBlock(value: "\(currentMonthSummary.completed)", label: "本月已撕")
                dividerLine
                statBlock(value: "\(max(0, min(99, Int(Double(snapshot.completedPageCount) / 90.0 * 100))))%", label: "保存进度")
                dividerLine
                statBlock(value: "\(snapshot.pendingTearCount)", label: "待补撕", color: AppTheme.Colors.error)
            }
        }
        .padding(18)
        .background(AppTheme.Colors.card, in: RoundedRectangle(cornerRadius: 14, style: .continuous))
        .overlay(PaperGrain(opacity: 0.20))
        .overlay(
            RoundedRectangle(cornerRadius: 14, style: .continuous)
                .stroke(AppTheme.Colors.outline.opacity(0.60), lineWidth: 1)
        )
        .shadow(color: AppTheme.Colors.shadow.opacity(0.25), radius: 18, x: 0, y: 12)
        .padding(.top, 8)
    }

    private var archiveCard: some View {
        AppSurfaceCard {
            VStack(alignment: .leading, spacing: 16) {
                AppSectionHeader(
                    "最近归档",
                    subtitle: "翻过的每一天都会收进归档，方便回看当天纸页。"
                ) {
                    Button {
                        router.showArchiveCenter()
                    } label: {
                        AppBadge("全部归档", tone: .muted, icon: "tray.full")
                    }
                    .buttonStyle(.plain)
                }

                if recentArchiveDates.isEmpty {
                    Text("你的第一张归档会从今天开始。完成撕页后，这里将显示最近翻过的历史页。")
                        .font(.subheadline)
                        .foregroundStyle(AppTheme.Colors.secondaryText)
                } else {
                    VStack(spacing: 10) {
                        ForEach(recentArchiveDates, id: \.self) { date in
                            Button {
                                router.showArchiveDetail(for: date)
                            } label: {
                                HStack {
                                    VStack(alignment: .leading, spacing: 4) {
                                        Text(AppDateFormatting.monthDay.string(from: date))
                                            .font(AppTheme.Typography.ui(18, weight: .semibold))
                                            .foregroundStyle(AppTheme.Colors.ink)

                                        Text("归档里会保留当天的信息、状态与一句话。")
                                            .font(.footnote)
                                            .foregroundStyle(AppTheme.Colors.secondaryText)
                                    }

                                    Spacer()

                                    AppBadge("查看纸页", tone: .muted, icon: "chevron.right")
                                }
                                .padding(14)
                                .background(AppTheme.Colors.paper, in: RoundedRectangle(cornerRadius: AppTheme.Metrics.compactRadius, style: .continuous))
                            }
                            .buttonStyle(.plain)
                        }
                    }
                }
            }
        }
    }

    private var dividerLine: some View {
        Rectangle()
            .fill(AppTheme.Colors.outline.opacity(0.65))
            .frame(width: 1, height: 34)
    }

    private func statBlock(value: String, label: String, color: Color = AppTheme.Colors.ink) -> some View {
        VStack(spacing: 3) {
            Text(value)
                .font(AppTheme.Typography.display(21, weight: .semibold))
                .foregroundStyle(color)

            Text(label)
                .font(.caption2)
                .foregroundStyle(AppTheme.Colors.secondaryText)
                .lineLimit(1)
                .minimumScaleFactor(0.75)
        }
        .frame(maxWidth: .infinity)
    }

    private func dayCell(for date: Date) -> some View {
        let status = status(for: date)
        let isCurrentDay = calendar.isDate(date, inSameDayAs: currentDate)

        return VStack(spacing: 5) {
            Text("\(calendar.component(.day, from: date))")
                .font(AppTheme.Typography.display(17, weight: isCurrentDay ? .semibold : .regular))
                .foregroundStyle(textColor(for: status))
                .frame(width: 36, height: 30)
                .background {
                    if status == .today {
                        Circle()
                            .stroke(AppTheme.Colors.primary, lineWidth: 1.8)
                            .frame(width: 34, height: 34)
                    }
                }

            if status == .torn || status == .pending {
                TornCorner(size: 10, color: status == .pending ? AppTheme.Colors.outline : AppTheme.Colors.paperShadow.opacity(0.76))
                    .rotationEffect(.degrees(-18))
                    .shadow(color: AppTheme.Colors.shadow.opacity(0.18), radius: 4, x: 0, y: 2)
            } else {
                Color.clear
                    .frame(width: 10, height: 10)
            }
        }
        .frame(maxWidth: .infinity)
        .frame(height: 54)
        .background(
            RoundedRectangle(cornerRadius: 16, style: .continuous)
                .fill(backgroundColor(for: status))
        )
        .overlay(
            RoundedRectangle(cornerRadius: 16, style: .continuous)
                .stroke(borderColor(for: status), lineWidth: status == .inactive ? 0.8 : 1)
        )
        .opacity(status == .future ? 0.72 : 1)
    }

    private func backgroundColor(for status: DayStatus) -> Color {
        switch status {
        case .inactive:
            AppTheme.Colors.card.opacity(0.72)
        case .torn:
            AppTheme.Colors.card
        case .pending:
            AppTheme.Colors.warning.opacity(0.12)
        case .today:
            AppTheme.Colors.accentBlue.opacity(0.10)
        case .future:
            AppTheme.Colors.card.opacity(0.45)
        }
    }

    private func borderColor(for status: DayStatus) -> Color {
        switch status {
        case .inactive:
            AppTheme.Colors.outline.opacity(0.45)
        case .torn:
            AppTheme.Colors.primary.opacity(0.28)
        case .pending:
            AppTheme.Colors.warning.opacity(0.58)
        case .today:
            AppTheme.Colors.primary
        case .future:
            AppTheme.Colors.outline.opacity(0.30)
        }
    }

    private func textColor(for status: DayStatus) -> Color {
        switch status {
        case .future:
            AppTheme.Colors.tertiaryText
        default:
            AppTheme.Colors.ink
        }
    }

    private func status(for date: Date) -> DayStatus {
        let normalizedDate = calendar.startOfDay(for: date)

        if normalizedDate > currentDate {
            return .future
        }

        if calendar.isDate(normalizedDate, inSameDayAs: currentDate), snapshot.isTodayCompleted == false {
            return .today
        }

        let dayKey = CalendarDay.dayKey(for: normalizedDate, calendar: calendar)
        if completedDayKeys.contains(dayKey) {
            return .torn
        }

        if let lastTearOffDate = snapshot.lastTearOffDate, normalizedDate <= lastTearOffDate {
            return .torn
        }

        if normalizedDate >= snapshot.trackingStartDate {
            return .pending
        }

        return .inactive
    }

    private func monthSummary(for monthAnchor: Date) -> (completed: Int, total: Int, progress: Double, progressText: String) {
        let anchor = browseService.startOfMonth(for: monthAnchor)
        guard let dayRange = calendar.range(of: .day, in: .month, for: anchor) else {
            return (0, 0, 0, "暂无记录")
        }

        let total = dayRange.count
        var completed = 0

        for day in dayRange {
            guard let date = calendar.date(byAdding: .day, value: day - 1, to: anchor) else {
                continue
            }

            let status = status(for: date)
            if status == .torn {
                completed += 1
            } else if calendar.isDate(date, inSameDayAs: currentDate), snapshot.isTodayCompleted {
                completed += 1
            }
        }

        let progress = total == 0 ? 0 : Double(completed) / Double(total)
        return (
            completed,
            total,
            progress,
            progress > 0 ? "已完成 \(Int(progress * 100))%" : "等待第一张翻页"
        )
    }

    private func resetToToday() {
        displayedMonthDate = browseService.startOfMonth(for: currentDate)
        displayMode = .month
    }
}
